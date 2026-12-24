import { test, before } from 'node:test'
import assert from 'node:assert/strict'
import { randomUUID } from 'node:crypto'
import { readFileSync, readdirSync } from 'node:fs'
import { PGlite } from '@electric-sql/pglite'

const here = (p) => new URL(p, import.meta.url)
const [sami, noor] = [1, 2].map((n) => `00000000-0000-0000-0000-00000000000${n}`)
let db

const as = (uid, sql, params) =>
  db.transaction(async (tx) => {
    await tx.query(`select set_config('request.uid', $1, true)`, [uid ?? ''])
    await tx.exec(`set local role ${uid ? 'authenticated' : 'anon'}`)
    return (await tx.query(sql, params)).rows
  })
const fails = (p, code) => assert.rejects(p, (e) => (assert.match(e.message, new RegExp(code)), true))
const day = async (u) => (await as(u, `select my_day(now() - interval '1 day', now() + interval '2 days') d`))[0].d
const send = (u, job, kind, data = {}, { id = randomUUID(), at = 'now()' } = {}) =>
  as(u, `select apply_change($1, $2, $3, $4, ${at})`, [id, job, kind, JSON.stringify(data)])
const inVan = async (u, part) => (await day(u)).van.find((p) => p.id === part).in_van
const job = async (id) => (await db.query('select * from jobs where id=$1', [id])).rows[0]
const signed = { name: 'Dev Anand', signature: [[100, 100, 200, 150]] }

before(async () => {
  db = new PGlite()
  await db.exec(readFileSync(here('auth_stub.sql'), 'utf8'))
  for (const f of readdirSync(here('../migrations')).sort()) await db.exec(readFileSync(here(`../migrations/${f}`), 'utf8'))
  await db.exec(readFileSync(here('../seed.sql'), 'utf8'))
  for (const [u, name] of [[sami, 'Sami'], [noor, 'Noor']]) await db.query('insert into auth.users values ($1, $2)', [u, { name }])
})

test('a technician gets their own day and nobody else’s', async () => {
  const a = await day(sami), b = await day(noor)
  assert.equal(a.jobs.length, 3)
  assert.equal(a.jobs[0].checks.length, 5)
  assert.equal(a.jobs[0].customer.name, 'Kestrel Coffee')
  assert.ok(!a.jobs.some((j) => b.jobs.some((k) => k.id === j.id)))
  await fails(send(noor, a.jobs[0].id, 'start'), 'not_yours')
})

test('the same change sent twice counts once', async () => {
  const id = (await day(sami)).jobs[0].id
  const once = randomUUID()
  await send(sami, id, 'start', {}, { at: `now() - interval '100 minutes'` })
  await send(sami, id, 'part', { part: 'cap', count: 1 }, { id: once })
  await send(sami, id, 'part', { part: 'cap', count: 1 }, { id: once })
  assert.equal(await inVan(sami, 'cap'), 3)
})

test('parts move between the van and the job, and never below zero', async () => {
  const id = (await day(sami)).jobs[0].id
  await send(sami, id, 'part', { part: 'gas', count: 3 })
  assert.equal(await inVan(sami, 'gas'), 1)
  await fails(send(sami, id, 'part', { part: 'gas', count: 5 }), 'not_in_van')
  assert.equal(await inVan(sami, 'gas'), 1)
  await send(sami, id, 'part', { part: 'gas', count: 2 })
  assert.equal(await inVan(sami, 'gas'), 2)
  await send(sami, id, 'part', { part: 'gas', count: 0 })
  assert.equal(await inVan(sami, 'gas'), 4)
  await fails(send(sami, id, 'part', { part: 'nothing', count: 1 }), 'bad_change')
})

test('a refused change leaves no trace, so it can be sent again once it makes sense', async () => {
  const id = (await day(sami)).jobs[1].id, change = randomUUID()
  await fails(send(sami, id, 'finish', signed, { id: change }), 'bad_change')
  assert.equal((await db.query('select 1 from changes where id=$1', [change])).rows.length, 0)
})

test('the office works out the price, at the prices of the day', async () => {
  const id = (await day(sami)).jobs[0].id
  await db.query(`update parts set price = 9900 where id='cap'`)
  await fails(send(sami, id, 'finish', { name: ' ', signature: [[1, 1]] }), 'bad_change')
  await fails(send(sami, id, 'finish', { name: 'Dev', signature: [] }), 'bad_change')
  await send(sami, id, 'finish', { ...signed, total: 1 })
  // 100 minutes: the visit, and two half hours started. One capacitor at the old price.
  assert.equal((await job(id)).total, 9500 + 2 * 3500 + 2800)
})

test('a closed job stays closed', async () => {
  const id = (await day(sami)).jobs[0].id
  await fails(send(sami, id, 'note', { text: 'One more thing' }), 'already_over')
  await fails(send(sami, id, 'fail', { reason: 'nobody' }), 'already_over')
})

test('the same rate as the app, to the second', async () => {
  const cost = async (s) => (await db.query(`select time_cost(now(), now() + $1 * interval '1 second') c`, [s])).rows[0].c
  assert.deepEqual([await cost(0), await cost(3600), await cost(3601), await cost(5400), await cost(5401)], [9500, 9500, 13000, 13000, 16500])
})

test('a phone whose clock runs ahead can’t start tomorrow', async () => {
  const id = (await day(noor)).jobs[0].id
  await send(noor, id, 'start', {}, { at: `now() + interval '1 day'` })
  assert.ok((await job(id)).started_at <= new Date(Date.now() + 1000))
})

test('photos only from your own folder', async () => {
  const id = (await day(noor)).jobs[0].id
  await fails(send(noor, id, 'shot', { shot: randomUUID(), when: 'before', path: `${sami}/x.jpg` }), 'bad_change')
  for (const n of [1, 2]) await send(noor, id, 'shot', { shot: randomUUID(), when: 'before', path: `${noor}/${n}.jpg` })
  assert.deepEqual((await day(noor)).jobs[0].shots.map((s) => s.path), [`${noor}/2.jpg`])
})

test('restocking fills what is short', async () => {
  assert.equal(await inVan(sami, 'cap'), 3)
  await send(sami, null, 'restock')
  assert.equal(await inVan(sami, 'cap'), 4)
})

test('no way in except the two functions', async () => {
  await fails(as(sami, 'select * from jobs'), 'permission denied')
  await fails(as(sami, 'update van set in_van = 99'), 'permission denied')
  await fails(as(null, 'select my_day(now(), now())'), 'permission denied')
})

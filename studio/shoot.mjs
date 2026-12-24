// Takes the two photos the demo uses. `node shoot.mjs test` for a quick proof,
// `node shoot.mjs film` for a size the promo can fill its frame with.
import { chromium } from 'playwright-core'
import { readFileSync, mkdirSync } from 'node:fs'
import sharp from 'sharp'
const quick = process.argv[2] === 'test', film = process.argv[2] === 'film'
const read = (f) => readFileSync(new URL(f, import.meta.url), 'utf8')
const [W, H] = quick ? [540, 675] : film ? [1620, 2025] : [1080, 1350], passes = quick ? 40 : 320
const browser = await chromium.launch({ executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe', args: ['--use-angle=d3d11', '--enable-gpu', '--ignore-gpu-blocklist'] })
const page = await browser.newPage()
page.on('console', (m) => console.log(m.text()))
await page.setContent(`<canvas id=c width=${W} height=${H}></canvas>`)
mkdirSync(quick ? 'proofs' : film ? '../build/photos' : '../assets/demo', { recursive: true })
for (const [name, clean] of [['before', 0], ['after', 1]]) {
  const began = Date.now()
  const url = await page.evaluate(async ({ unit, print, W, H, clean, passes }) => {
    const c = document.getElementById('c'), gl = c.getContext('webgl2', { preserveDrawingBuffer: true })
    gl.getExtension('EXT_color_buffer_float')
    const make = (fs) => { const p = gl.createProgram(); for (const [t, s] of [[gl.VERTEX_SHADER, '#version 300 es\nvoid main(){ vec2 p=vec2((gl_VertexID<<1)&2, gl_VertexID&2); gl_Position=vec4(p*2.-1.,0,1); }'], [gl.FRAGMENT_SHADER, fs]]) { const s_ = gl.createShader(t); gl.shaderSource(s_, s); gl.compileShader(s_); if (!gl.getShaderParameter(s_, gl.COMPILE_STATUS)) console.log(gl.getShaderInfoLog(s_)); gl.attachShader(p, s_) } gl.linkProgram(p); return p }
    const A = make(unit), B = make(print), U = (p, n) => gl.getUniformLocation(p, n)
    const tex = [0, 1].map(() => { const t = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, t); gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA32F, W, H); for (const k of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D, k, gl.NEAREST); const f = gl.createFramebuffer(); gl.bindFramebuffer(gl.FRAMEBUFFER, f); gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, t, 0); gl.clear(gl.COLOR_BUFFER_BIT); return { t, f } })
    gl.viewport(0, 0, W, H); gl.useProgram(A); gl.uniform2f(U(A, 'uSize'), W, H); gl.uniform1f(U(A, 'uClean'), clean); gl.enable(gl.SCISSOR_TEST)
    // In strips, so no single draw holds the GPU for long.
    for (let i = 0; i < passes; i++) {
      gl.uniform1i(U(A, 'uFrame'), i); gl.bindFramebuffer(gl.FRAMEBUFFER, tex[(i + 1) % 2].f); gl.bindTexture(gl.TEXTURE_2D, tex[i % 2].t)
      for (let y = 0; y < H; y += 225) { gl.scissor(0, y, W, 225); gl.drawArrays(gl.TRIANGLES, 0, 3); gl.finish() }
      if (i % 4 === 3) await new Promise((r) => setTimeout(r))
    }
    gl.disable(gl.SCISSOR_TEST); gl.useProgram(B); gl.uniform2f(U(B, 'uSize'), W, H); gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.bindTexture(gl.TEXTURE_2D, tex[passes % 2].t); gl.drawArrays(gl.TRIANGLES, 0, 3)
    return c.toDataURL('image/png')
  }, { unit: read('unit.glsl'), print: read('print.glsl'), W, H, clean, passes })
  const img = sharp(Buffer.from(url.split(',')[1], 'base64'))
  await (quick ? img.png().toFile(`proofs/${name}.png`) : img.median(3).jpeg({ quality: 88, mozjpeg: true }).toFile(`../${film ? 'build/photos' : 'assets/demo'}/${name}.jpg`))
  console.log(name, ((Date.now() - began) / 1000).toFixed(1) + 's')
}
await browser.close()

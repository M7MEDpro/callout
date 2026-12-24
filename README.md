# Callout

A repair technician's day: the jobs, the checks, the photos, the parts and the customer's signature, with or without signal. Flutter and Supabase.

[![Watch the promo](media/preview.webp)](media/promo.mp4)

[Watch the full promo, with sound](media/promo.mp4)

![Callout](media/cover.png)

## What's in it

- The day is a job pad with the next job on top. Open it, start it, and the clock and the price run.
- Checks to tick, a before and an after photo you wipe between, and parts taken from the van. The van knows what's missing by the evening.
- The customer signs the white sheet. It peels off, and the yellow copy with their signature is underneath.
- Everything is saved on the phone first and sent when there's signal. Close the app halfway through a job and nothing is lost.
- Buttons you can hit with gloves on, and layouts tested at the largest system text size.

## Running it

```
flutter pub get
flutter run
```

That starts the demo build, with an office that lives inside the phone. Tap the signal bars to lose the signal and get it back.

To put a real backend behind it, create a Supabase project and turn on anonymous sign-ins. Run `supabase/migrations` and then `supabase/seed.sql` against it, and pass the project's address and publishable key:

```
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=your-key
```

## Without signal

Every tap becomes a small change with its own id: this check is done, this part was used, this is the signature. The change is applied on the phone, written to disk and put in a queue. The queue goes out in order. If the reply gets lost and the same change is sent twice, the database sees the id and counts it once.

If the office refuses a change, the app says so and carries on with the rest, so one bad entry can't hold up the day.

## The database

The phone can call two functions, `my_day` and `apply_change`, and can't touch a table directly. The total is worked out on the server from its own prices and times. Stock in the van can't go below zero, and a signed job can't be changed.

## Tests

```
flutter test test
cd supabase/tests && npm install && npm test
```

The SQL tests run the real migration on PGlite, so they need no server.

## Good to know

- The customers are invented, and the air conditioner is a render. `studio/` path traces it, before and after.
- There is no office screen. Jobs are handed out in the Supabase tables, and the seed gives every new technician a sample day.
- Photos are kept in a private bucket, and each technician can only reach their own folder.
- Built and tried on an Android emulator. The iOS project is there but hasn't been built.
- The Supabase side is covered by the SQL tests. It has not been run against a hosted project.

`film/` holds the scripts that recorded the promo from the real app, frame by frame. The typeface is Atkinson Hyperlegible Next, under the Open Font License.

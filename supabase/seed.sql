-- Customers and parts, and a day of work handed to every technician who signs
-- in, so there is something to open. Drop the trigger once an office exists.
insert into customers (id, name, street, area, phone) values
  ('00000000-0000-0000-0001-000000000001', 'Kestrel Coffee', '402 Alder Row', 'Riverside', '+15550100102'),
  ('00000000-0000-0000-0001-000000000002', 'Harlow Dental', '18 Mercer Street', 'Centre', '+15550100103'),
  ('00000000-0000-0000-0001-000000000003', 'Northside Vets', '1190 Lombard Avenue', 'Northside', '+15550100104');

insert into parts (id, position, name, price) values
  ('cap', 1, 'Run capacitor', 2800),
  ('motor', 2, 'Fan motor', 14500),
  ('belt', 3, 'Fan belt', 1900),
  ('filter', 4, 'Air filter', 1600),
  ('gas', 5, 'Refrigerant, per pound', 4200),
  ('seal', 6, 'Door seal, per metre', 2200),
  ('thermo', 7, 'Thermostat', 7600);

create function sample_day() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_job uuid; r record;
begin
  insert into van select new.user_id, id, 4, 4 from parts;
  for r in select * from (values
    ('00000000-0000-0000-0001-000000000001'::uuid, 1, 'Air conditioner blows warm', 'Roof unit, 5 ton', 'Ask for Dev. The ladder is behind the bar.', 'Yearly service in June, all fine'),
    ('00000000-0000-0000-0001-000000000002'::uuid, 2, 'Compressor room too hot', 'Wall split, 2 ton', 'Second floor. Patients until one, keep it quiet.', 'Fitted new two years ago'),
    ('00000000-0000-0000-0001-000000000003'::uuid, 3, 'Medicine fridge alarm', 'Lab fridge, 130 litres', '', 'First visit')
  ) x(customer, n, problem, unit, access, last_time) loop
    insert into jobs (user_id, customer_id, at, problem, unit, access, last_time)
    values (new.user_id, r.customer, now() + r.n * interval '20 minutes', r.problem, r.unit, r.access, r.last_time)
    returning id into v_job;
    insert into job_checks (job_id, position, label)
    select v_job, n, l from unnest(array['Power off and locked', 'Coils cleaned', 'Fan and belt checked', 'Pressure read', 'Running at temperature']) with ordinality x(l, n);
  end loop;
  return new;
end $$;
revoke execute on function sample_day from public, anon, authenticated;
create trigger sample_day after insert on technicians for each row execute function sample_day();

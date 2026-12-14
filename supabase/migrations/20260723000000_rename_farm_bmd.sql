-- App rename: BM Farm / Bismillah Milk Farm -> BMD Farm / Bismillah Dairy Farm.
-- farms.name was originally seeded with the full/subtitle-style name, not
-- the short one, so it takes the new subtitle equivalent for consistency.
update public.farms set name = 'بسم اللہ ڈیری فارم' where name = 'بسم اللہ ملک فارم';

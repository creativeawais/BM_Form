// The default counter smoke test from `flutter create` no longer applies --
// BMFarmApp needs Supabase.initialize() (done in main()) before it can be
// pumped, so it isn't a fit for a plain widget test. Real verification for
// this app happens manually per-phase, as noted in the project instructions.

void main() {}

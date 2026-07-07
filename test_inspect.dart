import 'package:supabase/supabase.dart';

void main() async {
  final supabaseUrl = 'https://pjdgpkxccokvgqopibml.supabase.co';
  final supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBqZGdwa3hjY29rdmdxb3BpYm1sIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzMzNDU1NDYsImV4cCI6MjA4ODkyMTU0Nn0.2hVSKwsUIOcV_kzEpyOGpI-lvyzrr4RYElc-BB-x4So';
  final client = SupabaseClient(supabaseUrl, supabaseKey);

  print('--- DETAILED DB INSPECTION ---');

  // List all users
  try {
    final response = await client.from('users').select();
    print('Total users: ${response.length}');
    for (var u in response) {
      print('ID: ${u['id']} | Email: ${u['email']} | Name: ${u['name']} | Role: ${u['role']}');
    }
  } catch (e) {
    print('Error listing users: $e');
  }

  // Check queries with a dummy UUID if no users exist
  final dummyUserId = '00000000-0000-0000-0000-000000000000';
  
  // citizen_reports query
  try {
    final response = await client
        .from('citizen_reports')
        .select()
        .eq('citizen_id', dummyUserId)
        .order('createdat', ascending: false)
        .limit(5);
    print('citizen_reports query: Success (${response.length} rows)');
  } catch (e) {
    print('citizen_reports query Error: $e');
  }

  // abonnements query
  try {
    final response = await client
        .from('abonnements')
        .select('id, statut, created_at, pme_id, users!pme_id(name)')
        .eq('citoyen_id', dummyUserId)
        .order('created_at', ascending: false)
        .limit(5);
    print('abonnements query: Success (${response.length} rows)');
  } catch (e) {
    print('abonnements query Error: $e');
  }

  // citizen_subscriptions query
  try {
    final response = await client
        .from('citizen_subscriptions')
        .select('id, status, createdat, pme_id, users!pme_id(name)')
        .eq('citizen_id', dummyUserId)
        .order('createdat', ascending: false)
        .limit(5);
    print('citizen_subscriptions query: Success (${response.length} rows)');
  } catch (e) {
    print('citizen_subscriptions query Error: $e');
  }

  // getActiveAbonnement query
  try {
    final response = await client
        .from('abonnements')
        .select('*, users!pme_id(name)')
        .eq('citoyen_id', dummyUserId)
        .eq('statut', 'active')
        .maybeSingle();
    print('abonnements getActiveAbonnement query: Success');
  } catch (e) {
    print('abonnements getActiveAbonnement query Error: $e');
  }

  try {
    final response = await client
        .from('citizen_subscriptions')
        .select('id, citizen_id, pme_id, status, createdat, updatedat, users!pme_id(name)')
        .eq('citizen_id', dummyUserId)
        .eq('status', 'active')
        .maybeSingle();
    print('citizen_subscriptions getActiveAbonnement query: Success');
  } catch (e) {
    print('citizen_subscriptions getActiveAbonnement query Error: $e');
  }
}

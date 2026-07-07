import 'package:supabase/supabase.dart';

void main() async {
  final supabaseUrl = 'https://pjdgpkxccokvgqopibml.supabase.co';
  final supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBqZGdwa3hjY29rdmdxb3BpYm1sIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzMzNDU1NDYsImV4cCI6MjA4ODkyMTU0Nn0.2hVSKwsUIOcV_kzEpyOGpI-lvyzrr4RYElc-BB-x4So';
  final client = SupabaseClient(supabaseUrl, supabaseKey);

  print('--- DB TABLES INSPECTION ---');

  // Check payments table
  try {
    final response = await client.from('payments').select().limit(1);
    print('payments table query: Success. Output: $response');
  } catch (e) {
    print('payments table query error: $e');
  }

  // Check paiements table
  try {
    final response = await client.from('paiements').select().limit(1);
    print('paiements table query: Success. Output: $response');
  } catch (e) {
    print('paiements table query error: $e');
  }

  // Check citizen_subscriptions table
  try {
    final response = await client.from('citizen_subscriptions').select().limit(1);
    print('citizen_subscriptions table query: Success. Output: $response');
  } catch (e) {
    print('citizen_subscriptions table query error: $e');
  }

  // Check abonnements table
  try {
    final response = await client.from('abonnements').select().limit(1);
    print('abonnements table query: Success. Output: $response');
  } catch (e) {
    print('abonnements table query error: $e');
  }
}

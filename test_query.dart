import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  final supabaseUrl = 'https://pjdgpkxccokvgqopibml.supabase.co';
  final supabaseKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InBqZGdwa3hjY29rdmdxb3BpYm1sIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzMzNDU1NDYsImV4cCI6MjA4ODkyMTU0Nn0.2hVSKwsUIOcV_kzEpyOGpI-lvyzrr4RYElc-BB-x4So';
  
  // Initialize Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseKey,
  );
  
  final client = Supabase.instance.client;

  try {
    final response = await client
        .from('users')
        .select('id, name, role, location_commune, location_quartier, location_address, isactive')
        .eq('role', 'pme');
    print('PMEs list in database:');
    for (var user in response) {
      print('Name: ${user['name']} | Commune: ${user['location_commune']} | Quartier: ${user['location_quartier']} | Active: ${user['isactive']}');
    }
  } catch (e) {
    print('Error: $e');
  }
}

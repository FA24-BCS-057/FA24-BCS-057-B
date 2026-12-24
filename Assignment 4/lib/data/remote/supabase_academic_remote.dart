import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/cloud_config.dart';
import '../models/student_record.dart';
import 'academic_cloud_gateway.dart';

/// Real Supabase PostgreSQL implementation of [AcademicCloudGateway].
/// Never trusts connectivity checks alone — every operation runs with explicit
/// timeouts and categorized error handling so local SQLite edits are never lost.
class SupabaseAcademicRemote implements AcademicCloudGateway {
  SupabaseAcademicRemote({
    required CloudConnectionConfig config,
    this.requestTimeout = const Duration(seconds: 10),
  }) : _config = config {
    _rebuildClient();
  }

  static const String tableName = 'students';

  CloudConnectionConfig _config;
  SupabaseClient? _client;
  final Duration requestTimeout;

  @override
  bool get isConfigured => _config.isConfigured && _client != null;

  @override
  String get endpointLabel => _config.hostLabel;

  CloudConnectionConfig get config => _config;

  /// Dynamically reconfigures the Supabase client when settings change in-app.
  void updateConfig(CloudConnectionConfig nextConfig) {
    _config = nextConfig;
    _rebuildClient();
  }

  void _rebuildClient() {
    if (!_config.isConfigured) {
      _client = null;
      return;
    }
    _client = SupabaseClient(
      _config.url.trim(),
      _config.anonKey.trim(),
    );
  }

  SupabaseClient _requireClient() {
    if (!isConfigured || _client == null) {
      throw const CloudSyncException(
        kind: CloudSyncErrorKind.unconfigured,
        message:
            'Supabase cloud connection is not configured. Open Settings to add your project URL and public anon key.',
      );
    }
    return _client!;
  }

  @override
  Future<bool> checkHealth() async {
    if (!isConfigured || _client == null) return false;
    try {
      await _client!
          .from(tableName)
          .select('id')
          .limit(1)
          .timeout(requestTimeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<StudentRecord?> fetchById(String id) async {
    final client = _requireClient();
    try {
      final response = await client
          .from(tableName)
          .select()
          .eq('id', id)
          .maybeSingle()
          .timeout(requestTimeout);
      if (response == null) return null;
      return StudentRecord.fromRemoteMap(Map<String, dynamic>.from(response));
    } catch (error) {
      throw _translateError(error);
    }
  }

  @override
  Future<List<StudentRecord>> fetchAll() async {
    final client = _requireClient();
    try {
      final response = await client
          .from(tableName)
          .select()
          .order('updated_at', ascending: false)
          .timeout(requestTimeout);
      final list = response as List<dynamic>;
      return list
          .map((item) =>
              StudentRecord.fromRemoteMap(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (error) {
      throw _translateError(error);
    }
  }

  @override
  Future<StudentRecord> upsertStudent(StudentRecord record) async {
    final client = _requireClient();
    try {
      final response = await client
          .from(tableName)
          .upsert(record.toRemoteMap(), onConflict: 'id')
          .select()
          .single()
          .timeout(requestTimeout);
      return StudentRecord.fromRemoteMap(Map<String, dynamic>.from(response));
    } catch (error) {
      throw _translateError(error);
    }
  }

  CloudSyncException _translateError(Object error) {
    if (error is CloudSyncException) return error;
    if (error is TimeoutException) {
      return const CloudSyncException(
        kind: CloudSyncErrorKind.timeout,
        message: 'Cloud request timed out. Local record remains safely queued.',
      );
    }
    final errType = error.runtimeType.toString();
    if (errType.contains('SocketException') ||
        errType.contains('HttpException')) {
      return CloudSyncException(
        kind: CloudSyncErrorKind.network,
        message: 'Network unreachable while contacting Supabase: ${error.toString()}',
      );
    }
    if (error is PostgrestException) {
      final isConstraint =
          error.code == '23505' || error.message.toLowerCase().contains('unique');
      return CloudSyncException(
        kind: isConstraint
            ? CloudSyncErrorKind.constraint
            : CloudSyncErrorKind.server,
        code: error.code,
        message: isConstraint
            ? 'Cloud uniqueness conflict: ${error.message}'
            : 'Supabase PostgreSQL error: ${error.message}',
      );
    }
    final raw = error.toString();
    final lower = raw.toLowerCase();
    if (lower.contains('socket') ||
        lower.contains('failed host lookup') ||
        lower.contains('clientexception') ||
        lower.contains('connection')) {
      return CloudSyncException(
        kind: CloudSyncErrorKind.network,
        message: 'Unable to reach Supabase cloud host. Will retry automatically.',
      );
    }
    return CloudSyncException(
      kind: CloudSyncErrorKind.server,
      message: 'Unexpected cloud sync error: $raw',
    );
  }
}

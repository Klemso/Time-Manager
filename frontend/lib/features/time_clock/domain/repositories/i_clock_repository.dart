import '../../../../core/utils/api_result.dart';
import '../entities/clock_entry.dart';

abstract class IClockRepository {
  Future<ApiResult<ClockEntry?>> getLastEntry({required String userId});

  Future<ApiResult<List<ClockEntry>>> getHistory({
    required String userId,
    DateTime? startDate,
    DateTime? endDate,
    bool fetchAll = false,
    int page = 1,
    int pageSize = 20,
  });

  Future<ApiResult<ClockEntry>> clockIn({String? note});
  Future<ApiResult<ClockEntry>> clockOut({String? note});
  
  Future<ApiResult<ClockEntry>> createEntry({
    required String userId,
    required ClockType type,
    required DateTime timestamp,
    String? note,
  });
  
  Future<ApiResult<ClockEntry>> updateEntry({
    required String entryId,
    DateTime? timestamp,
    String? note,
  });

  Future<ApiResult<void>> deleteEntry(String entryId);
}
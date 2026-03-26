import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/payment_notification.dart';

class ProcessNotification {
  // This usecase will be responsible for parsing the notification
  // and deciding if it's a valid payment notification.
  // It will likely interact with a TransactionRepository to save it.
  
  Future<Either<Failure, void>> call(PaymentNotification notification) async {
    // TODO: Implement parsing logic
    return const Right(null);
  }
}

import 'package:equatable/equatable.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object> get props => [];
}

enum DashboardPeriod { today, week, month }

class LoadDashboardStats extends DashboardEvent {
  final DashboardPeriod period;
  const LoadDashboardStats({this.period = DashboardPeriod.today});

  @override
  List<Object> get props => [period];
}

class ToggleServiceEvent extends DashboardEvent {
  final bool isEnabled;
  const ToggleServiceEvent(this.isEnabled);

  @override
  List<Object> get props => [isEnabled];
}

class CheckServiceStatus extends DashboardEvent {}

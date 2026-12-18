import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

abstract interface class InternetMonitor {
  Stream<bool> get changes;
}

class DeviceInternetMonitor implements InternetMonitor {
  @override
  Stream<bool> get changes => InternetConnection().onStatusChange
      .map((status) => status == InternetStatus.connected)
      .distinct();
}

import '../models/customer.dart';
import 'spawn_manager.dart';

class CustomerManager {
  CustomerManager(this.spawnManager);

  final SpawnManager spawnManager;
  int _customerIdCounter = 0;
  Customer? currentCustomer;

  Customer spawnCustomer(int level) {
    _customerIdCounter++;
    final pesanan = spawnManager.generatePesanan(level);
    final patience = level == 1
        ? 30
        : level == 2
            ? 25
            : 20;

    final customer = Customer(
      id: _customerIdCounter,
      pesanan: pesanan,
      patience: patience,
    );
    currentCustomer = customer;
    return customer;
  }

  void markCustomerServed() {
    currentCustomer?.serve();
  }
}

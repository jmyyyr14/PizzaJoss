class Customer {
  Customer({
    required this.id,
    required this.pesanan,
    this.patience = 30,
    this.sudahDilayani = false,
  });

  final int id;
  final String pesanan;
  int patience;
  bool sudahDilayani;

  void serve() {
    sudahDilayani = true;
  }
}

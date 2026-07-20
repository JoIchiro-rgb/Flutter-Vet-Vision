import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:vet_vision/providers/VetAuthProvider.dart';
import 'package:vet_vision/services/firestore_service.dart';
import 'package:vet_vision/models/sale_model.dart';
import 'package:vet_vision/models/product_model.dart';
import 'package:vet_vision/models/service_model.dart';
import 'package:vet_vision/models/user_model.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vet_vision/util/constant.dart';

class SalesEntry extends StatefulWidget {
  final String branchId;

  const SalesEntry({super.key, required this.branchId});

  @override
  State<SalesEntry> createState() => _SalesEntryState();
}

class _SalesEntryState extends State<SalesEntry> {
  final FirestoreService _firestore = FirestoreService();
  bool _loading = true;
  List<Map<String, dynamic>> _salesHistory = [];
  List<ProductModel> _products = [];
  List<ServiceModel> _services = [];
  List<UserModel> _customers = [];
  String _branchName = '';

  // Add sale form state
  bool _isAddingSale = false;
  String? _selectedProductId;
  String? _selectedServiceId;
  String? _selectedCustomerId;
  int _quantity = 1;
  String _paymentMethod = 'Cash';
  final TextEditingController _quantityController = TextEditingController(
    text: '1',
  );

  @override
  void initState() {
    super.initState();
    _branchName = widget.branchId == 'BR001' ? 'Ibaan' : 'San Jose';
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final branchId = widget.branchId;
      _branchName = branchId == 'BR001' ? 'Ibaan' : 'San Jose';

      // Load products
      final productSnapshot = await _firestore.products.get();
      _products = productSnapshot.docs
          .map(
            (doc) => ProductModel.fromMap(
              doc.id,
              doc.data() as Map<String, dynamic>,
            ),
          )
          .toList();

      // Load services
      final serviceSnapshot = await _firestore.services.get();
      _services = serviceSnapshot.docs
          .map(
            (doc) => ServiceModel.fromMap(
              doc.id,
              doc.data() as Map<String, dynamic>,
            ),
          )
          .toList();

      // Load customers
      final customerSnapshot = await _firestore.users
          .where('role', isEqualTo: 'customer')
          .get();
      _customers = customerSnapshot.docs
          .map(
            (doc) =>
                UserModel.fromMap(doc.id, doc.data() as Map<String, dynamic>),
          )
          .toList();

      // Load sales for this branch only
      final salesSnapshot = await _firestore.sales
          .where('branchId', isEqualTo: branchId)
          .limit(20)
          .get();

      List<SaleModel> allSales = [];
      for (var doc in salesSnapshot.docs) {
        try {
          final sale = SaleModel.fromMap(
            doc.id,
            doc.data() as Map<String, dynamic>,
          );
          allSales.add(sale);
        } catch (e) {
          print('Error parsing sale: $e');
        }
      }

      allSales.sort((a, b) => b.saleDate.compareTo(a.saleDate));

      List<Map<String, dynamic>> history = [];
      for (var sale in allSales) {
        try {
          final docRef = _firestore.sales.doc(sale.saleId);
          final itemsSnapshot = await docRef.collection('items').get();
          final items = itemsSnapshot.docs
              .map(
                (itemDoc) => SaleItemModel.fromMap(itemDoc.id, itemDoc.data()),
              )
              .toList();

          if (items.isNotEmpty) {
            for (var item in items) {
              history.add({
                'date': sale.saleDate,
                'itemName': item.itemName,
                'price': item.unitPrice,
                'quantity': item.quantity,
                'amount': item.subtotal,
                'saleId': sale.saleId,
              });
            }
          } else {
            history.add({
              'date': sale.saleDate,
              'itemName': 'Sale #${sale.saleId.substring(0, 6)}',
              'price': sale.totalAmount,
              'quantity': 1,
              'amount': sale.totalAmount,
              'saleId': sale.saleId,
            });
          }
        } catch (e) {
          history.add({
            'date': sale.saleDate,
            'itemName': 'Sale #${sale.saleId.substring(0, 6)}',
            'price': sale.totalAmount,
            'quantity': 1,
            'amount': sale.totalAmount,
            'saleId': sale.saleId,
          });
        }
      }

      setState(() {
        _salesHistory = history;
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      print('Error loading sales entry data: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error loading data: $e')));
    }
  }

  // ===== All the add product/service sale methods remain the same =====
  // I'll include them here for completeness, but they are unchanged

  Future<void> _addProductSale() async {
    if (_selectedProductId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a product')));
      return;
    }
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a customer')));
      return;
    }

    setState(() => _isAddingSale = true);

    try {
      final user = Provider.of<VetAuthProvider>(
        context,
        listen: false,
      ).currentUser;

      final product = _products.firstWhere(
        (p) => p.productId == _selectedProductId,
      );
      final unitPrice = product.unitPrice;
      final subtotal = unitPrice * _quantity;
      final saleId = _firestore.sales.doc().id;

      final sale = SaleModel(
        saleId: saleId,
        branchId: widget.branchId, // ✅ Use passed branch
        staffId: user?.userId ?? '',
        customerId: _selectedCustomerId,
        totalAmount: subtotal,
        paymentMethod: _paymentMethod,
        saleDate: DateTime.now(),
      );

      await _firestore.sales.doc(saleId).set(sale.toMap());

      final item = SaleItemModel(
        saleItemId: _firestore.sales.doc(saleId).collection('items').doc().id,
        productId: product.productId,
        serviceId: null,
        itemName: product.productName,
        quantity: _quantity,
        unitPrice: unitPrice,
        subtotal: subtotal,
      );

      await _firestore.sales
          .doc(saleId)
          .collection('items')
          .doc(item.saleItemId)
          .set(item.toMap());

      // Update inventory for this branch
      final inventorySnapshot = await _firestore.inventory
          .where('productId', isEqualTo: product.productId)
          .where('branchId', isEqualTo: widget.branchId)
          .get();

      if (inventorySnapshot.docs.isNotEmpty) {
        final invDoc = inventorySnapshot.docs.first;
        final data = invDoc.data() as Map<String, dynamic>;
        final currentQty = (data['quantity'] ?? 0) as int;
        final newQty = currentQty - _quantity;
        if (newQty >= 0) {
          await invDoc.reference.update({
            'quantity': newQty,
            'lastUpdated': FieldValue.serverTimestamp(),
          });
        } else {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('Not enough stock!')));
          setState(() => _isAddingSale = false);
          return;
        }
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Product sale recorded successfully!')),
      );

      _resetForm();
      _loadData();
    } catch (e) {
      setState(() => _isAddingSale = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _addServiceSale() async {
    if (_selectedServiceId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a service')));
      return;
    }
    if (_selectedCustomerId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a customer')));
      return;
    }

    setState(() => _isAddingSale = true);

    try {
      final user = Provider.of<VetAuthProvider>(
        context,
        listen: false,
      ).currentUser;

      final service = _services.firstWhere(
        (s) => s.serviceId == _selectedServiceId,
      );
      final unitPrice = service.price;
      final subtotal = unitPrice * _quantity;
      final saleId = _firestore.sales.doc().id;

      final sale = SaleModel(
        saleId: saleId,
        branchId: widget.branchId, // ✅ Use passed branch
        staffId: user?.userId ?? '',
        customerId: _selectedCustomerId,
        totalAmount: subtotal,
        paymentMethod: _paymentMethod,
        saleDate: DateTime.now(),
      );

      await _firestore.sales.doc(saleId).set(sale.toMap());

      final item = SaleItemModel(
        saleItemId: _firestore.sales.doc(saleId).collection('items').doc().id,
        productId: service.serviceId,
        serviceId: service.serviceId,
        itemName: service.serviceName,
        quantity: _quantity,
        unitPrice: unitPrice,
        subtotal: subtotal,
      );

      await _firestore.sales
          .doc(saleId)
          .collection('items')
          .doc(item.saleItemId)
          .set(item.toMap());

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Service sale recorded successfully!')),
      );

      _resetForm();
      _loadData();
    } catch (e) {
      setState(() => _isAddingSale = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _resetForm() {
    setState(() {
      _selectedProductId = null;
      _selectedServiceId = null;
      _selectedCustomerId = null;
      _quantity = 1;
      _quantityController.text = '1';
      _paymentMethod = 'Cash';
      _isAddingSale = false;
    });
  }

  void _showProductSaleDialog() {
    if (_products.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No products available. Please refresh.')),
      );
      return;
    }
    if (_customers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No customers available. Please refresh.'),
        ),
      );
      return;
    }

    setState(() {
      _selectedProductId = null;
      _selectedServiceId = null;
    });
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Add Product Sale'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedProductId,
                      hint: const Text('Select Product'),
                      items: _products.map((p) {
                        return DropdownMenuItem(
                          value: p.productId,
                          child: Text('${p.productName} - ₱${p.unitPrice}'),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setDialogState(() => _selectedProductId = val),
                      decoration: const InputDecoration(labelText: 'Product'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCustomerId,
                      hint: const Text('Select Customer'),
                      items: _customers.map((c) {
                        return DropdownMenuItem(
                          value: c.userId,
                          child: Text('${c.firstName} ${c.lastName}'),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setDialogState(() => _selectedCustomerId = val),
                      decoration: const InputDecoration(labelText: 'Customer'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _quantityController,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      keyboardType: TextInputType.number,
                      onChanged: (val) {
                        setDialogState(() {
                          _quantity = int.tryParse(val) ?? 1;
                          if (_quantity < 1) _quantity = 1;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _paymentMethod,
                      items: const [
                        DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                        DropdownMenuItem(value: 'GCash', child: Text('GCash')),
                        DropdownMenuItem(value: 'Maya', child: Text('Maya')),
                        DropdownMenuItem(
                          value: 'Credit Card',
                          child: Text('Credit Card'),
                        ),
                      ],
                      onChanged: (val) =>
                          setDialogState(() => _paymentMethod = val!),
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: _isAddingSale
                    ? null
                    : () {
                        Navigator.pop(context);
                        _addProductSale();
                      },
                child: _isAddingSale
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Add Sale'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showServiceSaleDialog() {
    if (_services.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No services available. Please refresh.')),
      );
      return;
    }
    if (_customers.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No customers available. Please refresh.'),
        ),
      );
      return;
    }

    setState(() {
      _selectedServiceId = null;
      _selectedProductId = null;
    });
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Add Service Sale'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 300,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: _selectedServiceId,
                      hint: const Text('Select Service'),
                      items: _services.map((s) {
                        return DropdownMenuItem(
                          value: s.serviceId,
                          child: Text('${s.serviceName} - ₱${s.price}'),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setDialogState(() => _selectedServiceId = val),
                      decoration: const InputDecoration(labelText: 'Service'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedCustomerId,
                      hint: const Text('Select Customer'),
                      items: _customers.map((c) {
                        return DropdownMenuItem(
                          value: c.userId,
                          child: Text('${c.firstName} ${c.lastName}'),
                        );
                      }).toList(),
                      onChanged: (val) =>
                          setDialogState(() => _selectedCustomerId = val),
                      decoration: const InputDecoration(labelText: 'Customer'),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _quantityController,
                      decoration: const InputDecoration(labelText: 'Quantity'),
                      keyboardType: TextInputType.number,
                      onChanged: (val) {
                        setDialogState(() {
                          _quantity = int.tryParse(val) ?? 1;
                          if (_quantity < 1) _quantity = 1;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _paymentMethod,
                      items: const [
                        DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                        DropdownMenuItem(value: 'GCash', child: Text('GCash')),
                        DropdownMenuItem(value: 'Maya', child: Text('Maya')),
                        DropdownMenuItem(
                          value: 'Credit Card',
                          child: Text('Credit Card'),
                        ),
                      ],
                      onChanged: (val) =>
                          setDialogState(() => _paymentMethod = val!),
                      decoration: const InputDecoration(
                        labelText: 'Payment Method',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: _isAddingSale
                    ? null
                    : () {
                        Navigator.pop(context);
                        _addServiceSale();
                      },
                child: _isAddingSale
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Add Sale'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Record new sale',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.refresh, color: AppColors.primary),
                        onPressed: _loadData,
                        tooltip: 'Refresh sales history',
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_branchName Branch — Staff access',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),

                  // Add Product Sale Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Add product sale',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'This checkout is for customers buying products physically in-store today.',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _showProductSaleDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Add Service Sale Card
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Add service sale',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'This checkout is for customers who are availing in-clinic services or check-ups for their pets today.',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: _showServiceSaleDialog,
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.warning,
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Sale History
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Sale History',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _loadData,
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text('Refresh'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: _salesHistory.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.history,
                                    size: 48,
                                    color: Colors.grey,
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    'No sales recorded yet.',
                                    style: TextStyle(color: Colors.grey),
                                  ),
                                ],
                              ),
                            ),
                          )
                        : SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: DataTable(
                              columnSpacing: 12,
                              columns: const [
                                DataColumn(label: Text('Date')),
                                DataColumn(label: Text('Item')),
                                DataColumn(label: Text('Price')),
                                DataColumn(label: Text('Qty')),
                                DataColumn(label: Text('Amount')),
                              ],
                              rows: _salesHistory.map((item) {
                                return DataRow(
                                  cells: [
                                    DataCell(
                                      Text(
                                        DateFormat(
                                          'MM-dd-yy HH:mm',
                                        ).format(item['date'] as DateTime),
                                      ),
                                    ),
                                    DataCell(
                                      SizedBox(
                                        width: 120,
                                        child: Text(
                                          item['itemName'],
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                    DataCell(
                                      Text(
                                        '₱${(item['price'] as double).toStringAsFixed(2)}',
                                      ),
                                    ),
                                    DataCell(Text('${item['quantity']}')),
                                    DataCell(
                                      Text(
                                        '₱${(item['amount'] as double).toStringAsFixed(2)}',
                                      ),
                                    ),
                                  ],
                                );
                              }).toList(),
                            ),
                          ),
                  ),
                ],
              ),
            ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:vet_vision/models/user_model.dart';
import 'package:vet_vision/models/branch_model.dart';
import 'package:vet_vision/models/pet_model.dart';
import 'package:vet_vision/models/medical_record_model.dart';
import 'package:vet_vision/models/product_model.dart';
import 'package:vet_vision/models/inventory_model.dart';
import 'package:vet_vision/models/sale_model.dart';
import 'package:vet_vision/models/service_model.dart';
import 'package:vet_vision/models/notification_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ---------- Users ----------
  CollectionReference get users => _firestore.collection('users');

  Future<void> addUser(UserModel user) async {
    await users.doc(user.userId).set(user.toMap());
  }

  Future<UserModel?> getUser(String userId) async {
    DocumentSnapshot doc = await users.doc(userId).get();
    if (doc.exists) {
      return UserModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  Future<void> updateUser(UserModel user) async {
    await users.doc(user.userId).update(user.toMap());
  }

  Future<void> deleteUser(String userId) async {
    await users.doc(userId).delete();
  }

  // ---------- Branches ----------
  CollectionReference get branches => _firestore.collection('branches');

  Future<void> addBranch(BranchModel branch) async {
    await branches.doc(branch.branchId).set(branch.toMap());
  }

  Future<BranchModel?> getBranch(String branchId) async {
    DocumentSnapshot doc = await branches.doc(branchId).get();
    if (doc.exists) {
      return BranchModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  Future<void> updateBranch(BranchModel branch) async {
    await branches.doc(branch.branchId).update(branch.toMap());
  }

  Future<void> deleteBranch(String branchId) async {
    await branches.doc(branchId).delete();
  }

  // ---------- Pets ----------
  CollectionReference get pets => _firestore.collection('pets');

  Future<void> addPet(PetModel pet) async {
    await pets.doc(pet.petId).set(pet.toMap());
  }

  Future<PetModel?> getPet(String petId) async {
    DocumentSnapshot doc = await pets.doc(petId).get();
    if (doc.exists) {
      return PetModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  Future<void> updatePet(PetModel pet) async {
    await pets.doc(pet.petId).update(pet.toMap());
  }

  Future<void> deletePet(String petId) async {
    await pets.doc(petId).delete();
  }

  Stream<List<PetModel>> getPetsForOwner(String ownerId) {
    return pets.where('ownerId', isEqualTo: ownerId).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map(
            (doc) =>
                PetModel.fromMap(doc.id, doc.data() as Map<String, dynamic>),
          )
          .toList();
    });
  }

  // ---------- Medical Records ----------
  CollectionReference get medicalRecords =>
      _firestore.collection('medicalRecords');

  Future<void> addMedicalRecord(MedicalRecordModel record) async {
    await medicalRecords.doc(record.recordId).set(record.toMap());
  }

  Future<void> updateMedicalRecord(MedicalRecordModel record) async {
    await medicalRecords.doc(record.recordId).update(record.toMap());
  }

  Future<void> deleteMedicalRecord(String recordId) async {
    await medicalRecords.doc(recordId).delete();
  }

  Stream<List<MedicalRecordModel>> getMedicalRecordsForPet(String petId) {
    return medicalRecords.where('petId', isEqualTo: petId).snapshots().map((
      snapshot,
    ) {
      return snapshot.docs
          .map(
            (doc) => MedicalRecordModel.fromMap(
              doc.id,
              doc.data() as Map<String, dynamic>,
            ),
          )
          .toList();
    });
  }

  // ---------- Products (plural - for admin management) ----------
  CollectionReference get products => _firestore.collection('products');

  // ✅ ADD THIS: Product (singular - for forecasting)
  CollectionReference get product => _firestore.collection('product');

  Future<void> addProduct(ProductModel product) async {
    await products.doc(product.productId).set(product.toMap());
  }

  Future<void> updateProduct(ProductModel product) async {
    await products.doc(product.productId).update(product.toMap());
  }

  Future<void> deleteProduct(String productId) async {
    await products.doc(productId).delete();
  }

  // ---------- Inventory ----------
  CollectionReference get inventory => _firestore.collection('inventory');

  Future<void> addInventory(InventoryModel inv) async {
    await inventory.doc(inv.inventoryId).set(inv.toMap());
  }

  Future<void> updateInventory(InventoryModel inv) async {
    await inventory.doc(inv.inventoryId).update(inv.toMap());
  }

  Future<void> deleteInventory(String inventoryId) async {
    await inventory.doc(inventoryId).delete();
  }

  // ---------- Sales ----------
  CollectionReference get sales => _firestore.collection('sales');

  Future<void> addSale(SaleModel sale) async {
    await sales.doc(sale.saleId).set(sale.toMap());
  }

  Future<void> updateSale(SaleModel sale) async {
    await sales.doc(sale.saleId).update(sale.toMap());
  }

  Future<void> deleteSale(String saleId) async {
    await sales.doc(saleId).delete();
  }

  // ---------- Services ----------
  CollectionReference get services => _firestore.collection('services');

  Future<void> addService(ServiceModel service) async {
    await services.doc(service.serviceId).set(service.toMap());
  }

  Future<void> updateService(ServiceModel service) async {
    await services.doc(service.serviceId).update(service.toMap());
  }

  Future<void> deleteService(String serviceId) async {
    await services.doc(serviceId).delete();
  }

  // ---------- Notifications ----------
  CollectionReference get notifications =>
      _firestore.collection('notification');

  Future<void> addNotification(NotificationModel notif) async {
    await notifications.doc(notif.notificationId).set(notif.toMap());
  }

  Future<void> updateNotification(NotificationModel notif) async {
    await notifications.doc(notif.notificationId).update(notif.toMap());
  }

  Future<void> deleteNotification(String notificationId) async {
    await notifications.doc(notificationId).delete();
  }
}

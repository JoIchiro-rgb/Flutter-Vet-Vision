import 'package:firebase_auth/firebase_auth.dart';
import 'package:vet_vision/models/user_model.dart';
import 'package:vet_vision/services/firestore_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirestoreService _firestore = FirestoreService();

  Stream<User?> get user => _auth.authStateChanges();

  Future<UserModel?> getUser(String uid) async {
    return await _firestore.getUser(uid);
  }

  Future<UserModel?> getUserByEmail(String email) async {
    final snapshot = await _firestore.users
        .where('email', isEqualTo: email)
        .get();
    if (snapshot.docs.isNotEmpty) {
      final doc = snapshot.docs.first;
      return UserModel.fromMap(doc.id, doc.data() as Map<String, dynamic>);
    }
    return null;
  }

  Future<UserModel?> signInWithEmail(String email, String password) async {
    UserModel? firestoreUser = await getUserByEmail(email);
    if (firestoreUser == null) {
      return null;
    }

    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? firebaseUser = result.user;
      if (firebaseUser == null) return null;

      UserModel? existing = await _firestore.getUser(firebaseUser.uid);
      if (existing != null) {
        return existing;
      } else {
        await _firestore.deleteUser(firestoreUser.userId);
        UserModel updated = UserModel(
          userId: firebaseUser.uid,
          branchId: firestoreUser.branchId,
          firstName: firestoreUser.firstName,
          lastName: firestoreUser.lastName,
          username: firestoreUser.username,
          email: firestoreUser.email,
          password: firestoreUser.password,
          gender: firestoreUser.gender,
          contactNumber: firestoreUser.contactNumber,
          birthday: firestoreUser.birthday,
          role: firestoreUser.role,
          status: firestoreUser.status,
          createdAt: firestoreUser.createdAt,
        );
        await _firestore.addUser(updated);
        return updated;
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        try {
          UserCredential result = await _auth.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
          User? firebaseUser = result.user;
          if (firebaseUser != null) {
            await _firestore.deleteUser(firestoreUser.userId);
            UserModel updated = UserModel(
              userId: firebaseUser.uid,
              branchId: firestoreUser.branchId,
              firstName: firestoreUser.firstName,
              lastName: firestoreUser.lastName,
              username: firestoreUser.username,
              email: firestoreUser.email,
              password: firestoreUser.password,
              gender: firestoreUser.gender,
              contactNumber: firestoreUser.contactNumber,
              birthday: firestoreUser.birthday,
              role: firestoreUser.role,
              status: firestoreUser.status,
              createdAt: firestoreUser.createdAt,
            );
            await _firestore.addUser(updated);
            await _auth.signInWithEmailAndPassword(
              email: email,
              password: password,
            );
            return updated;
          }
        } catch (createError) {
          print('Error creating Auth user: $createError');
          return null;
        }
      } else {
        print('Sign-in error: $e');
        return null;
      }
    }
    return null;
  }

  // ✅ This is where the password is saved to Firestore
  Future<UserModel?> signUpWithEmail({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String username,
    required String role,
    String? branchId,
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? firebaseUser = result.user;
      if (firebaseUser != null) {
        UserModel newUser = UserModel(
          userId: firebaseUser.uid,
          branchId: branchId,
          firstName: firstName,
          lastName: lastName,
          username: username,
          email: email,
          password: password, // ✅ Password saved here
          role: role,
          status: 'active',
          createdAt: DateTime.now(),
        );
        await _firestore.addUser(newUser);
        return newUser;
      }
      return null;
    } catch (e) {
      print('SignUp error: $e');
      return null;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}

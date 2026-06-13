import 'dart:io';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:like_button/like_button.dart';
import 'package:shimmer/shimmer.dart';
import 'package:badges/badges.dart' as badges;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  DatabaseHelper.instance.database;
  runApp(const FlutterGramApp());
}

// ========== DATABASE HELPER CLASS ==========
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('fluttergram.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE notifications (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              user_id INTEGER NOT NULL,
              type TEXT NOT NULL,
              message TEXT NOT NULL,
              related_id INTEGER,
              timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
              is_read INTEGER DEFAULT 0,
              FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
            )
          ''');
        }
      },
    );
  }

  Future _createDB(Database db, int version) async {
    // Users table
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        password TEXT NOT NULL,
        image_path TEXT,
        bio TEXT,
        created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');

    // Posts table
    await db.execute('''
      CREATE TABLE posts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        image_path TEXT NOT NULL,
        caption TEXT,
        timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    // Likes table
    await db.execute('''
      CREATE TABLE likes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        post_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        UNIQUE(post_id, user_id),
        FOREIGN KEY (post_id) REFERENCES posts (id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    // Comments table
    await db.execute('''
      CREATE TABLE comments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        post_id INTEGER NOT NULL,
        user_id INTEGER NOT NULL,
        text TEXT NOT NULL,
        timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (post_id) REFERENCES posts (id) ON DELETE CASCADE,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    // Notifications table
    await db.execute('''
      CREATE TABLE notifications (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        type TEXT NOT NULL,
        message TEXT NOT NULL,
        related_id INTEGER,
        timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
        is_read INTEGER DEFAULT 0,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    // Insert default user for testing
    await db.insert('users', {
      'name': 'FlutterGram User',
      'email': 'user@fluttergram.com',
      'password': 'password123',
      'image_path': '',
      'bio': 'Welcome to FlutterGram! 👋'
    });
  }

  // User operations
  Future<int> insertUser(Map<String, dynamic> user) async {
    final db = await instance.database;
    return await db.insert('users', user);
  }

  Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await instance.database;
    final results = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<Map<String, dynamic>?> getUserById(int id) async {
    final db = await instance.database;
    final results = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> updateUser(int userId, Map<String, dynamic> updates) async {
    final db = await instance.database;
    return await db.update(
      'users',
      updates,
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<int> deleteUser(int userId) async {
    final db = await instance.database;
    return await db.delete(
      'users',
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  // Post operations
  Future<int> insertPost(Map<String, dynamic> post) async {
    final db = await instance.database;
    return await db.insert('posts', post);
  }

  Future<List<Map<String, dynamic>>> getPostsByUserId(int userId) async {
    final db = await instance.database;
    return await db.query(
      'posts',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getAllPosts() async {
    final db = await instance.database;
    return await db.query(
      'posts',
      orderBy: 'timestamp DESC',
    );
  }

  Future<Map<String, dynamic>?> getPostById(int postId) async {
    final db = await instance.database;
    final results = await db.query(
      'posts',
      where: 'id = ?',
      whereArgs: [postId],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> deletePost(int postId) async {
    final db = await instance.database;
    return await db.delete(
      'posts',
      where: 'id = ?',
      whereArgs: [postId],
    );
  }

  Future<int> deletePostsByUserId(int userId) async {
    final db = await instance.database;
    return await db.delete(
      'posts',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  // Like operations
  Future<int> likePost(int postId, int userId) async {
    final db = await instance.database;
    try {
      return await db.insert('likes', {
        'post_id': postId,
        'user_id': userId,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      return -1;
    }
  }

  Future<int> unlikePost(int postId, int userId) async {
    final db = await instance.database;
    return await db.delete(
      'likes',
      where: 'post_id = ? AND user_id = ?',
      whereArgs: [postId, userId],
    );
  }

  Future<int> getLikeCount(int postId) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM likes WHERE post_id = ?',
      [postId],
    );
    return result.first['count'] as int;
  }

  Future<bool> isPostLiked(int postId, int userId) async {
    final db = await instance.database;
    final result = await db.query(
      'likes',
      where: 'post_id = ? AND user_id = ?',
      whereArgs: [postId, userId],
    );
    return result.isNotEmpty;
  }

  Future<int> deleteLikesByUserId(int userId) async {
    final db = await instance.database;
    return await db.delete(
      'likes',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  // Comment operations
  Future<int> addComment(Map<String, dynamic> comment) async {
    final db = await instance.database;
    return await db.insert('comments', comment);
  }

  Future<List<Map<String, dynamic>>> getCommentsForPost(int postId) async {
    final db = await instance.database;
    return await db.query(
      'comments',
      where: 'post_id = ?',
      whereArgs: [postId],
      orderBy: 'timestamp ASC',
    );
  }

  Future<int> getCommentCount(int postId) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM comments WHERE post_id = ?',
      [postId],
    );
    return result.first['count'] as int;
  }

  Future<int> deleteComment(int commentId) async {
    final db = await instance.database;
    return await db.delete(
      'comments',
      where: 'id = ?',
      whereArgs: [commentId],
    );
  }

  Future<int> deleteCommentsByUserId(int userId) async {
    final db = await instance.database;
    return await db.delete(
      'comments',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  // Notification operations
  Future<int> addNotification(Map<String, dynamic> notification) async {
    final db = await instance.database;
    return await db.insert('notifications', notification);
  }

  Future<List<Map<String, dynamic>>> getNotificationsForUser(int userId) async {
    final db = await instance.database;
    return await db.query(
      'notifications',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
    );
  }

  Future<int> getUnreadNotificationCount(int userId) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM notifications WHERE user_id = ? AND is_read = 0',
      [userId],
    );
    return result.first['count'] as int;
  }

  Future<int> markAllAsRead(int userId) async {
    final db = await instance.database;
    return await db.update(
      'notifications',
      {'is_read': 1},
      where: 'user_id = ? AND is_read = 0',
      whereArgs: [userId],
    );
  }

  Future<int> markAsRead(int notificationId) async {
    final db = await instance.database;
    return await db.update(
      'notifications',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [notificationId],
    );
  }

  Future<int> deleteNotification(int notificationId) async {
    final db = await instance.database;
    return await db.delete(
      'notifications',
      where: 'id = ?',
      whereArgs: [notificationId],
    );
  }

  Future<int> deleteNotificationsByUserId(int userId) async {
    final db = await instance.database;
    return await db.delete(
      'notifications',
      where: 'user_id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> close() async {
    final db = await instance.database;
    db.close();
  }
}

// ========== DATA SERVICE CLASS ==========
class DataService {
  static final DataService _instance = DataService._internal();
  factory DataService() => _instance;
  DataService._internal();

  Map<String, dynamic>? currentUser;

  Future<bool> registerUser({
    required String name,
    required String email,
    required String password,
    required String imagePath,
  }) async {
    try {
      final existingUser = await DatabaseHelper.instance.getUserByEmail(email);
      if (existingUser != null) {
        return false;
      }

      final userId = await DatabaseHelper.instance.insertUser({
        'name': name,
        'email': email,
        'password': password,
        'image_path': imagePath,
        'bio': 'New FlutterGram user 🌟',
      });

      if (userId > 0) {
        currentUser = await DatabaseHelper.instance.getUserById(userId);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> loginUser({
    required String email,
    required String password,
  }) async {
    try {
      final user = await DatabaseHelper.instance.getUserByEmail(email);

      if (user != null && user['password'] == password) {
        currentUser = user;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> deleteAccount(String email, String password) async {
    try {
      if (currentUser == null) return false;

      // Verify credentials
      final user = await DatabaseHelper.instance.getUserByEmail(email);
      if (user == null || user['password'] != password) {
        return false;
      }

      final userId = currentUser!['id'] as int;

      // Delete user data in correct order (due to foreign key constraints)
      await DatabaseHelper.instance.deleteNotificationsByUserId(userId);
      await DatabaseHelper.instance.deleteCommentsByUserId(userId);
      await DatabaseHelper.instance.deleteLikesByUserId(userId);
      await DatabaseHelper.instance.deletePostsByUserId(userId);
      final result = await DatabaseHelper.instance.deleteUser(userId);

      if (result > 0) {
        currentUser = null;
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  Future<bool> postImage(String imagePath, {String caption = ''}) async {
    try {
      if (currentUser == null) {
        return false;
      }

      final postId = await DatabaseHelper.instance.insertPost({
        'user_id': currentUser!['id'],
        'image_path': imagePath,
        'caption': caption,
        'timestamp': DateTime.now().toIso8601String(),
      });

      // Add notification for post creation
      await DatabaseHelper.instance.addNotification({
        'user_id': currentUser!['id'],
        'type': 'post',
        'message': caption.isNotEmpty
            ? 'You posted: "${caption.length > 50 ? caption.substring(0, 50) + '...' : caption}"'
            : 'You posted a new photo',
        'related_id': postId,
        'timestamp': DateTime.now().toIso8601String(),
        'is_read': 0,
      });

      return postId > 0;
    } catch (e) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> getPostsForUser() async {
    if (currentUser == null) return [];

    return await DatabaseHelper.instance.getPostsByUserId(currentUser!['id']);
  }

  Future<List<Map<String, dynamic>>> getLatestPosts() async {
    return await DatabaseHelper.instance.getAllPosts();
  }

  Future<Map<String, dynamic>?> getUserDetails(int userId) async {
    return await DatabaseHelper.instance.getUserById(userId);
  }

  Future<bool> likePost(int postId) async {
    if (currentUser == null) return false;

    final result = await DatabaseHelper.instance.likePost(postId, currentUser!['id']);

    if (result > 0) {
      // Add notification for like
      await DatabaseHelper.instance.addNotification({
        'user_id': currentUser!['id'],
        'type': 'like',
        'message': 'You liked a post',
        'related_id': postId,
        'timestamp': DateTime.now().toIso8601String(),
        'is_read': 0,
      });
    }

    return result > 0;
  }

  Future<bool> unlikePost(int postId) async {
    if (currentUser == null) return false;

    final result = await DatabaseHelper.instance.unlikePost(postId, currentUser!['id']);
    return result > 0;
  }

  Future<int> getLikeCount(int postId) async {
    return await DatabaseHelper.instance.getLikeCount(postId);
  }

  Future<bool> isPostLiked(int postId) async {
    if (currentUser == null) return false;
    return await DatabaseHelper.instance.isPostLiked(postId, currentUser!['id']);
  }

  Future<bool> addComment(int postId, String text) async {
    if (currentUser == null) return false;

    final result = await DatabaseHelper.instance.addComment({
      'post_id': postId,
      'user_id': currentUser!['id'],
      'text': text,
      'timestamp': DateTime.now().toIso8601String(),
    });

    if (result > 0) {
      // Add notification for comment
      await DatabaseHelper.instance.addNotification({
        'user_id': currentUser!['id'],
        'type': 'comment',
        'message': 'You commented: "${text.length > 50 ? text.substring(0, 50) + '...' : text}"',
        'related_id': postId,
        'timestamp': DateTime.now().toIso8601String(),
        'is_read': 0,
      });
    }

    return result > 0;
  }

  Future<List<Map<String, dynamic>>> getCommentsForPost(int postId) async {
    return await DatabaseHelper.instance.getCommentsForPost(postId);
  }

  Future<int> getCommentCount(int postId) async {
    return await DatabaseHelper.instance.getCommentCount(postId);
  }

  Future<bool> updateProfile(String name, String bio, String? imagePath) async {
    if (currentUser == null) return false;

    final updates = {
      'name': name,
      'bio': bio,
    };

    if (imagePath != null && imagePath.isNotEmpty) {
      updates['image_path'] = imagePath;
    }

    final result = await DatabaseHelper.instance.updateUser(currentUser!['id'], updates);

    if (result > 0) {
      currentUser = await DatabaseHelper.instance.getUserById(currentUser!['id']);

      // Add notification for profile update
      String message = 'You updated your profile';
      if (name != currentUser!['name']) {
        message += ' • Name changed';
      }
      if (bio != currentUser!['bio']) {
        message += ' • Bio updated';
      }
      if (imagePath != null) {
        message += ' • Profile picture changed';
      }

      await DatabaseHelper.instance.addNotification({
        'user_id': currentUser!['id'],
        'type': 'profile_update',
        'message': message,
        'related_id': currentUser!['id'],
        'timestamp': DateTime.now().toIso8601String(),
        'is_read': 0,
      });
    }

    return result > 0;
  }

  Future<bool> deletePost(int postId) async {
    if (currentUser == null) return false;

    final post = await DatabaseHelper.instance.getPostById(postId);
    if (post == null) return false;

    if (post['user_id'] != currentUser!['id']) return false;

    final result = await DatabaseHelper.instance.deletePost(postId);

    if (result > 0) {
      // Add notification for post deletion
      await DatabaseHelper.instance.addNotification({
        'user_id': currentUser!['id'],
        'type': 'post_deleted',
        'message': 'You deleted a post',
        'related_id': postId,
        'timestamp': DateTime.now().toIso8601String(),
        'is_read': 0,
      });
    }

    return result > 0;
  }

  Future<bool> deleteComment(int commentId, int postId) async {
    if (currentUser == null) return false;

    final comments = await DatabaseHelper.instance.getCommentsForPost(postId);
    final comment = comments.firstWhere(
          (c) => c['id'] == commentId,
      orElse: () => {},
    );

    if (comment.isEmpty) return false;

    final post = await DatabaseHelper.instance.getPostById(postId);
    if (post == null) return false;

    if (comment['user_id'] == currentUser!['id'] || post['user_id'] == currentUser!['id']) {
      final result = await DatabaseHelper.instance.deleteComment(commentId);

      if (result > 0) {
        // Add notification for comment deletion
        await DatabaseHelper.instance.addNotification({
          'user_id': currentUser!['id'],
          'type': 'comment_deleted',
          'message': 'You deleted a comment',
          'related_id': postId,
          'timestamp': DateTime.now().toIso8601String(),
          'is_read': 0,
        });
      }

      return result > 0;
    }

    return false;
  }

  // Notification methods
  Future<List<Map<String, dynamic>>> getNotifications() async {
    if (currentUser == null) return [];
    return await DatabaseHelper.instance.getNotificationsForUser(currentUser!['id']);
  }

  Future<int> getUnreadNotificationCount() async {
    if (currentUser == null) return 0;
    return await DatabaseHelper.instance.getUnreadNotificationCount(currentUser!['id']);
  }

  Future<bool> markAllNotificationsAsRead() async {
    if (currentUser == null) return false;
    final result = await DatabaseHelper.instance.markAllAsRead(currentUser!['id']);
    return result > 0;
  }

  Future<bool> markNotificationAsRead(int notificationId) async {
    if (currentUser == null) return false;
    final result = await DatabaseHelper.instance.markAsRead(notificationId);
    return result > 0;
  }

  Future<bool> deleteNotification(int notificationId) async {
    if (currentUser == null) return false;
    final result = await DatabaseHelper.instance.deleteNotification(notificationId);
    return result > 0;
  }

  Future<Map<String, dynamic>?> getPostById(int postId) async {
    return await DatabaseHelper.instance.getPostById(postId);
  }

  void logout() {
    currentUser = null;
  }
}

// ========== MAIN APP ==========
class FlutterGramApp extends StatelessWidget {
  const FlutterGramApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FlutterGram',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Color(0xFFE1306C),
          primary: Color(0xFFE1306C),
          secondary: Color(0xFF405DE6),
        ),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: Colors.black),
          titleTextStyle: GoogleFonts.pacifico(
            fontSize: 28,
            color: Color(0xFF262626),
          ),
        ),
        useMaterial3: true,
      ),
      initialRoute: 'login',
      routes: {
        'register': (context) => RegisterPage(),
        'login': (context) => LoginPage(),
        'home': (context) => HomePage(),
        'comments': (context) => CommentsPage(),
        'notifications': (context) => NotificationsPage(),
        'postView': (context) => PostViewPage(),
        'userProfile': (context) => UserProfilePage(),
        'deleteAccount': (context) => DeleteAccountPage(),
      },
    );
  }
}

// ========== LOGIN PAGE ==========
class LoginPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return _LoginPageState();
  }
}

class _LoginPageState extends State<LoginPage> {
  double? _deviceHeight, _deviceWidth;
  final DataService _dataService = DataService();
  final GlobalKey<FormState> _loginFormKey = GlobalKey<FormState>();

  // Controllers for text fields
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    _deviceHeight = MediaQuery.of(ctx).size.height;
    _deviceWidth = MediaQuery.of(ctx).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: _deviceWidth! * 0.08),
            height: _deviceHeight! * 0.9,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _logoWidget(),
                _welcomeText(),
                _loginForm(),
                _loginButton(ctx),
                _registerPageLink(ctx),
                _testCredentials(ctx),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _logoWidget() {
    return Column(
      children: [
        SizedBox(height: 20),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'FlutterGram',
            style: GoogleFonts.pacifico(
              fontSize: 48,
              color: Color(0xFFE1306C),
            ),
          ),
        ),
        SizedBox(height: 10),
        Text(
          'Share your moments',
          style: GoogleFonts.roboto(
            fontSize: 16,
            color: Colors.grey[600],
            fontWeight: FontWeight.w300,
          ),
        ),
      ],
    );
  }

  Widget _welcomeText() {
    return Column(
      children: [
        Text(
          'Welcome Back',
          style: GoogleFonts.roboto(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Color(0xFF262626),
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Sign in to continue',
          style: GoogleFonts.roboto(
            fontSize: 16,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _loginForm() {
    return Container(
      child: Form(
        key: _loginFormKey,
        child: Column(
          children: [
            _emailTextField(),
            SizedBox(height: 20),
            _passwordTextField(),
          ],
        ),
      ),
    );
  }

  Widget _emailTextField() {
    return TextFormField(
      controller: _emailController,
      decoration: InputDecoration(
        hintText: "Email",
        prefixIcon: Icon(Icons.email_outlined, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
      validator: (_value) {
        bool _result = _value!.contains(
          RegExp(
              r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$"),
        );
        return _result ? null : "Please enter a valid email";
      },
    );
  }

  Widget _passwordTextField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: true,
      decoration: InputDecoration(
        hintText: "Password",
        prefixIcon: Icon(Icons.lock_outline, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
      validator: (_value) => _value!.length > 6
          ? null
          : "Password must be at least 6 characters",
    );
  }

  Widget _loginButton(BuildContext ctx) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : () => _loginUser(ctx),
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFE1306C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        child: _isLoading
            ? SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : Text(
          "Login",
          style: GoogleFonts.roboto(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _registerPageLink(BuildContext ctx) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Don't have an account? ",
          style: GoogleFonts.roboto(
            color: Colors.grey[600],
          ),
        ),
        GestureDetector(
          onTap: () => Navigator.pushNamed(ctx, 'register'),
          child: Text(
            "Sign Up",
            style: GoogleFonts.roboto(
              color: Color(0xFF405DE6),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _testCredentials(BuildContext ctx) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _emailController.text = 'user@fluttergram.com';
          _passwordController.text = 'password123';
        });
        _loginUser(ctx);
      },
      child: Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.auto_awesome, color: Color(0xFFE1306C), size: 16),
            SizedBox(width: 8),
            Text(
              'Use Test Account',
              style: GoogleFonts.roboto(
                color: Color(0xFFE1306C),
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _loginUser(BuildContext ctx) async {
    if (_loginFormKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      bool _result = await _dataService.loginUser(
          email: _emailController.text,
          password: _passwordController.text
      );

      setState(() {
        _isLoading = false;
      });

      if (_result) {
        Navigator.popAndPushNamed(ctx, 'home');
      } else {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('Invalid email or password'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }
}

// ========== REGISTER PAGE ==========
class RegisterPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return _RegisterPageState();
  }
}

class _RegisterPageState extends State<RegisterPage> {
  double? _deviceHeight, _deviceWidth;
  final DataService _dataService = DataService();
  final GlobalKey<FormState> _registerFormKey = GlobalKey<FormState>();

  // Controllers for text fields
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  String? _imagePath;
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext ctx) {
    _deviceHeight = MediaQuery.of(ctx).size.height;
    _deviceWidth = MediaQuery.of(ctx).size.width;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text('FlutterGram'),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(ctx),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Container(
            padding: EdgeInsets.symmetric(horizontal: _deviceWidth! * 0.08),
            child: Column(
              children: [
                SizedBox(height: _deviceHeight! * 0.02),
                _titleWidget(),
                SizedBox(height: _deviceHeight! * 0.04),
                _profileImageWidget(),
                SizedBox(height: _deviceHeight! * 0.04),
                _registrationForm(),
                SizedBox(height: _deviceHeight! * 0.04),
                _registerButton(ctx),
                SizedBox(height: _deviceHeight! * 0.04),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleWidget() {
    return Column(
      children: [
        Text(
          'Create Account',
          style: GoogleFonts.roboto(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            color: Color(0xFF262626),
          ),
        ),
        SizedBox(height: 8),
        Text(
          'Join FlutterGram community',
          style: GoogleFonts.roboto(
            fontSize: 16,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _profileImageWidget() {
    return GestureDetector(
      onTap: _pickImage,
      child: Stack(
        children: [
          Container(
            height: 120,
            width: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey[200],
              border: Border.all(color: Color(0xFFE1306C), width: 3),
              image: _imagePath != null
                  ? DecorationImage(
                image: FileImage(File(_imagePath!)),
                fit: BoxFit.cover,
              )
                  : null,
            ),
            child: _imagePath == null
                ? Center(
              child: Icon(
                Icons.add_a_photo,
                size: 40,
                color: Colors.grey[500],
              ),
            )
                : null,
          ),
          if (_imagePath != null)
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                padding: EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Color(0xFFE1306C),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(Icons.edit, color: Colors.white, size: 16),
              ),
            ),
        ],
      ),
    );
  }

  Widget _registrationForm() {
    return Form(
      key: _registerFormKey,
      child: Column(
        children: [
          _nameTextField(),
          SizedBox(height: 20),
          _emailTextField(),
          SizedBox(height: 20),
          _passwordTextField(),
          SizedBox(height: 20),
          _confirmPasswordTextField(),
        ],
      ),
    );
  }

  Widget _nameTextField() {
    return TextFormField(
      controller: _nameController,
      decoration: InputDecoration(
        hintText: "Full Name",
        prefixIcon: Icon(Icons.person_outline, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
      validator: (_value) =>
      _value!.length > 0 ? null : "Please enter your name",
    );
  }

  Widget _emailTextField() {
    return TextFormField(
      controller: _emailController,
      decoration: InputDecoration(
        hintText: "Email",
        prefixIcon: Icon(Icons.email_outlined, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
      validator: (_value) {
        bool _result = _value!.contains(
          RegExp(
              r"^[a-zA-Z0-9.!#$%&'*+/=?^_`{|}~-]+@[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?(?:\.[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?)*$"),
        );
        return _result ? null : "Please enter a valid email";
      },
    );
  }

  Widget _passwordTextField() {
    return TextFormField(
      controller: _passwordController,
      obscureText: true,
      decoration: InputDecoration(
        hintText: "Password",
        prefixIcon: Icon(Icons.lock_outline, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
      validator: (_value) => _value!.length > 6
          ? null
          : "Password must be at least 6 characters",
    );
  }

  Widget _confirmPasswordTextField() {
    return TextFormField(
      controller: _confirmPasswordController,
      obscureText: true,
      decoration: InputDecoration(
        hintText: "Confirm Password",
        prefixIcon: Icon(Icons.lock_outline, color: Colors.grey),
        filled: true,
        fillColor: Colors.grey[50],
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
      validator: (_value) {
        if (_value != _passwordController.text) {
          return "Passwords do not match";
        }
        return null;
      },
    );
  }

  Widget _registerButton(BuildContext ctx) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isLoading ? null : () => _registerUser(ctx),
        style: ElevatedButton.styleFrom(
          backgroundColor: Color(0xFFE1306C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 2,
        ),
        child: _isLoading
            ? SizedBox(
          height: 24,
          width: 24,
          child: CircularProgressIndicator(
            color: Colors.white,
            strokeWidth: 2,
          ),
        )
            : Text(
          "Create Account",
          style: GoogleFonts.roboto(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _imagePath = image.path;
      });
    }
  }

  void _registerUser(BuildContext ctx) async {
    if (_registerFormKey.currentState!.validate()) {
      if (_imagePath == null) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('Please select a profile image'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      bool _result = await _dataService.registerUser(
        name: _nameController.text,
        email: _emailController.text,
        password: _passwordController.text,
        imagePath: _imagePath!,
      );

      setState(() {
        _isLoading = false;
      });

      if (_result) {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('Account created successfully!'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
        await Future.delayed(Duration(seconds: 1));
        Navigator.popAndPushNamed(ctx, 'home');
      } else {
        ScaffoldMessenger.of(ctx).showSnackBar(
          SnackBar(
            content: Text('Email already exists'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    }
  }
}

// ========== POST VIEW PAGE ==========
class PostViewPage extends StatefulWidget {
  @override
  State<PostViewPage> createState() => _PostViewPageState();
}

class _PostViewPageState extends State<PostViewPage> {
  final DataService _dataService = DataService();
  late Map<String, dynamic> _post;
  Map<String, dynamic>? _user;
  int _likeCount = 0;
  bool _isLiked = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)!.settings.arguments as Map;
      _post = args['post'];
      _loadPostData();
    });
  }

  Future<void> _loadPostData() async {
    setState(() {
      _isLoading = true;
    });

    _user = await _dataService.getUserDetails(_post['user_id']);
    _likeCount = await _dataService.getLikeCount(_post['id']);
    _isLiked = await _dataService.isPostLiked(_post['id']);

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Post'),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFFE1306C)))
          : SingleChildScrollView(
        child: Column(
          children: [
            // Post Header
            Padding(
              padding: EdgeInsets.all(16),
              child: GestureDetector(
                onTap: () {
                  Navigator.pushNamed(
                    context,
                    'userProfile',
                    arguments: {'userId': _post['user_id']},
                  );
                },
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Color(0xFFE1306C), width: 2),
                        image: _user != null && _user!['image_path'] != null && _user!['image_path'].toString().isNotEmpty
                            ? DecorationImage(
                          image: FileImage(File(_user!['image_path'].toString())),
                          fit: BoxFit.cover,
                        )
                            : null,
                      ),
                      child: _user == null || _user!['image_path'] == null || _user!['image_path'].toString().isEmpty
                          ? Center(
                        child: Icon(
                          Icons.person,
                          size: 20,
                          color: Colors.grey[500],
                        ),
                      )
                          : null,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _user?['name'] ?? 'Unknown User',
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Color(0xFF262626),
                            ),
                          ),
                          Text(
                            _formatDateTime(DateTime.parse(_post['timestamp'])),
                            style: GoogleFonts.roboto(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Image
            Container(
              height: 400,
              width: double.infinity,
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: FileImage(File(_post['image_path'].toString())),
                  fit: BoxFit.cover,
                ),
              ),
            ),

            // Actions
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      LikeButton(
                        size: 28,
                        isLiked: _isLiked,
                        likeCount: _likeCount,
                        countBuilder: (count, isLiked, text) {
                          return Text(
                            text,
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isLiked ? Color(0xFFE1306C) : Colors.grey[600],
                            ),
                          );
                        },
                        likeCountAnimationType: LikeCountAnimationType.part,
                        onTap: (isLiked) async {
                          if (isLiked) {
                            await _dataService.unlikePost(_post['id']);
                            setState(() {
                              _likeCount--;
                              _isLiked = false;
                            });
                          } else {
                            await _dataService.likePost(_post['id']);
                            setState(() {
                              _likeCount++;
                              _isLiked = true;
                            });
                          }
                          return !isLiked;
                        },
                      ),
                    ],
                  ),

                  // Caption
                  if (_post['caption'] != null && _post['caption'].toString().isNotEmpty) ...[
                    SizedBox(height: 8),
                    RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${_user?['name']} ',
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Color(0xFF262626),
                            ),
                          ),
                          TextSpan(
                            text: _post['caption'].toString(),
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              color: Color(0xFF262626),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

// ========== NOTIFICATIONS PAGE ==========
class NotificationsPage extends StatefulWidget {
  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final DataService _dataService = DataService();
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true;
    });

    final notifications = await _dataService.getNotifications();
    _unreadCount = await _dataService.getUnreadNotificationCount();

    setState(() {
      _notifications = notifications;
      _isLoading = false;
    });
  }

  Future<void> _markAllAsRead() async {
    await _dataService.markAllNotificationsAsRead();
    _loadNotifications();
  }

  Future<void> _deleteNotification(int notificationId) async {
    await _dataService.deleteNotification(notificationId);
    _loadNotifications();
  }

  Future<void> _markAsRead(int notificationId) async {
    await _dataService.markNotificationAsRead(notificationId);
    _loadNotifications();
  }

  Widget _getNotificationIcon(String type) {
    switch (type) {
      case 'post':
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFFE1306C).withOpacity(0.1),
          ),
          child: Center(
            child: Icon(
              Icons.add_photo_alternate,
              color: Color(0xFFE1306C),
              size: 20,
            ),
          ),
        );
      case 'like':
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.red.withOpacity(0.1),
          ),
          child: Center(
            child: Icon(
              Icons.favorite,
              color: Colors.red,
              size: 20,
            ),
          ),
        );
      case 'comment':
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.blue.withOpacity(0.1),
          ),
          child: Center(
            child: Icon(
              Icons.comment,
              color: Colors.blue,
              size: 20,
            ),
          ),
        );
      case 'profile_update':
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.green.withOpacity(0.1),
          ),
          child: Center(
            child: Icon(
              Icons.person,
              color: Colors.green,
              size: 20,
            ),
          ),
        );
      case 'post_deleted':
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.orange.withOpacity(0.1),
          ),
          child: Center(
            child: Icon(
              Icons.delete_outline,
              color: Colors.orange,
              size: 20,
            ),
          ),
        );
      case 'comment_deleted':
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.deepOrange.withOpacity(0.1),
          ),
          child: Center(
            child: Icon(
              Icons.do_not_disturb,
              color: Colors.deepOrange,
              size: 20,
            ),
          ),
        );
      default:
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.grey.withOpacity(0.1),
          ),
          child: Center(
            child: Icon(
              Icons.notifications,
              color: Colors.grey,
              size: 20,
            ),
          ),
        );
    }
  }

  String _getTimeAgo(String timestamp) {
    final now = DateTime.now();
    final dateTime = DateTime.parse(timestamp);
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  Future<void> _handleNotificationTap(Map<String, dynamic> notification) async {
    final type = notification['type'];
    final relatedId = notification['related_id'];

    if (relatedId == null) return;

    // Mark only this notification as read
    await _markAsRead(notification['id']);

    if (type == 'like') {
      // Navigate to post view for like notifications
      final post = await _dataService.getPostById(relatedId);
      if (post != null && mounted) {
        Navigator.pop(context); // Close notifications page
        Navigator.pushNamed(
          context,
          'postView',
          arguments: {
            'postId': relatedId,
            'post': post,
          },
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Post no longer available'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } else if (type == 'post' || type == 'comment' || type == 'post_deleted' || type == 'comment_deleted') {
      // Navigate to comments for other notifications
      final post = await _dataService.getPostById(relatedId);
      if (post != null && mounted) {
        Navigator.pop(context); // Close notifications page
        Navigator.pushNamed(
          context,
          'comments',
          arguments: {
            'postId': relatedId,
            'post': post,
          },
        );
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Post no longer available'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Notifications'),
        centerTitle: true,
        actions: [
          if (_unreadCount > 0)
            Container(
              margin: EdgeInsets.only(right: 16),
              child: ElevatedButton.icon(
                onPressed: _markAllAsRead,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFFE1306C),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  elevation: 1,
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                icon: Icon(Icons.done_all, size: 18),
                label: Text(
                  'Read All',
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadNotifications,
        color: Color(0xFFE1306C),
        child: _isLoading
            ? _shimmerLoader()
            : _notifications.isEmpty
            ? _emptyState()
            : ListView.builder(
          padding: EdgeInsets.all(16),
          itemCount: _notifications.length,
          itemBuilder: (context, index) {
            final notification = _notifications[index];
            final isRead = notification['is_read'] == 1;

            return Dismissible(
              key: Key('notification_${notification['id']}'),
              direction: DismissDirection.endToStart,
              background: Container(
                color: Colors.red,
                alignment: Alignment.centerRight,
                padding: EdgeInsets.only(right: 20),
                child: Icon(Icons.delete, color: Colors.white),
              ),
              onDismissed: (direction) {
                _deleteNotification(notification['id']);
              },
              child: GestureDetector(
                onTap: () => _handleNotificationTap(notification),
                child: Container(
                  margin: EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: isRead ? Colors.white : Color(0xFFE1306C).withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.grey.withOpacity(0.1),
                    ),
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    leading: _getNotificationIcon(notification['type']),
                    title: Text(
                      notification['message'],
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        fontWeight: isRead ? FontWeight.normal : FontWeight.w600,
                        color: Color(0xFF262626),
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        _getTimeAgo(notification['timestamp']),
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),
                    trailing: !isRead
                        ? Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFE1306C),
                      ),
                    )
                        : null,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _shimmerLoader() {
    return ListView.builder(
      padding: EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            margin: EdgeInsets.only(bottom: 12),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.grey[300],
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 12,
                        width: double.infinity,
                        color: Colors.grey[300],
                      ),
                      SizedBox(height: 8),
                      Container(
                        height: 10,
                        width: 80,
                        color: Colors.grey[300],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.notifications_off_outlined,
            size: 80,
            color: Colors.grey[300],
          ),
          SizedBox(height: 20),
          Text(
            'No notifications yet',
            style: GoogleFonts.roboto(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[500],
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Your activities will appear here',
            style: GoogleFonts.roboto(
              fontSize: 14,
              color: Colors.grey[400],
            ),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              (context.findAncestorStateOfType<_HomePageState>())?._postImage();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFE1306C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Create Your First Post',
              style: GoogleFonts.roboto(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ========== USER PROFILE PAGE ==========
class UserProfilePage extends StatefulWidget {
  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
  final DataService _dataService = DataService();
  Map<String, dynamic>? _user;
  List<Map<String, dynamic>> _userPosts = [];
  bool _isLoading = true;
  int _totalLikes = 0;
  int _totalComments = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)!.settings.arguments as Map;
      final userId = args['userId'];
      _loadUserData(userId);
    });
  }

  Future<void> _loadUserData(int userId) async {
    setState(() {
      _isLoading = true;
    });

    _user = await _dataService.getUserDetails(userId);
    if (_user != null) {
      _userPosts = await DatabaseHelper.instance.getPostsByUserId(userId);

      // Calculate total likes and comments
      for (var post in _userPosts) {
        _totalLikes += await _dataService.getLikeCount(post['id']);
        _totalComments += await _dataService.getCommentCount(post['id']);
      }
    }

    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_user?['name'] ?? 'Profile'),
        centerTitle: true,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator(color: Color(0xFFE1306C)))
          : _user == null
          ? Center(child: Text('User not found'))
          : SingleChildScrollView(
        child: Column(
          children: [
            // Profile Header
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
              ),
              child: Column(
                children: [
                  // Profile Image
                  Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Color(0xFFE1306C), width: 3),
                      image: _user!['image_path'] != null && _user!['image_path'].toString().isNotEmpty
                          ? DecorationImage(
                        image: FileImage(File(_user!['image_path'].toString())),
                        fit: BoxFit.cover,
                      )
                          : null,
                    ),
                    child: _user!['image_path'] == null || _user!['image_path'].toString().isEmpty
                        ? Center(
                      child: Icon(
                        Icons.person,
                        size: 50,
                        color: Colors.grey[500],
                      ),
                    )
                        : null,
                  ),

                  SizedBox(height: 16),

                  // User Info
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text(
                        _user!['name'],
                        style: GoogleFonts.roboto(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF262626),
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _user!['bio'] ?? 'No bio yet',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        _user!['email'] ?? '',
                        style: GoogleFonts.roboto(
                          fontSize: 12,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 20),

                  // Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _statItem(_userPosts.length, 'Posts'),
                      _statItem(_totalLikes, 'Likes'),
                      _statItem(_totalComments, 'Comments'),
                    ],
                  ),
                ],
              ),
            ),

            // Posts Grid
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Posts',
                    style: GoogleFonts.roboto(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF262626),
                    ),
                  ),
                  SizedBox(height: 12),
                  _userPosts.isEmpty
                      ? _emptyPostsState()
                      : GridView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                    ),
                    itemCount: _userPosts.length,
                    itemBuilder: (context, index) {
                      final post = _userPosts[index];
                      return _postGridItem(post);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(int count, String label) {
    return Column(
      children: [
        Text(
          '$count',
          style: GoogleFonts.roboto(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF262626),
          ),
        ),
        Text(
          label,
          style: GoogleFonts.roboto(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _emptyPostsState() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.photo_camera_outlined,
            size: 60,
            color: Colors.grey[300],
          ),
          SizedBox(height: 16),
          Text(
            'No posts yet',
            style: GoogleFonts.roboto(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey[500],
            ),
          ),
        ],
      ),
    );
  }

  Widget _postGridItem(Map<String, dynamic> post) {
    return GestureDetector(
      onTap: () {
        Navigator.pushNamed(
          context,
          'postView',
          arguments: {
            'postId': post['id'],
            'post': post,
          },
        );
      },
      child: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: FileImage(File(post['image_path'].toString())),
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

// ========== DELETE ACCOUNT PAGE ==========
class DeleteAccountPage extends StatefulWidget {
  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final DataService _dataService = DataService();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _showWarning = true;
  bool _isChecked = false;
  bool _showVerificationForm = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _deleteAccount(BuildContext context) async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      final success = await _dataService.deleteAccount(
        _emailController.text,
        _passwordController.text,
      );

      setState(() {
        _isLoading = false;
      });

      if (success) {
        Navigator.pushNamedAndRemoveUntil(
          context,
          'login',
              (route) => false,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Account deleted successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Invalid credentials or error occurred'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Delete Account'),
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Warning Section
              if (_showWarning)
                Container(
                  padding: EdgeInsets.all(16),
                  margin: EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, color: Colors.red, size: 24),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Irreversible Action',
                              style: GoogleFonts.roboto(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Colors.red,
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        'This action will permanently delete your account and all associated data including:',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          color: Colors.grey[700],
                        ),
                      ),
                      SizedBox(height: 8),
                      _warningItem('All your posts and photos'),
                      _warningItem('All likes and comments'),
                      _warningItem('Your profile information'),
                      _warningItem('All notifications'),
                      SizedBox(height: 12),
                      Text(
                        'This process cannot be undone. Please verify your identity to proceed.',
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Colors.red,
                        ),
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Checkbox(
                            value: _isChecked,
                            onChanged: (value) {
                              setState(() {
                                _isChecked = value ?? false;
                              });
                            },
                            activeColor: Colors.red,
                          ),
                          Expanded(
                            child: Text(
                              'I understand the consequences',
                              style: GoogleFonts.roboto(
                                fontSize: 14,
                                color: Colors.grey[700],
                              ),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isChecked
                              ? () {
                            setState(() {
                              _showWarning = false;
                              _showVerificationForm = true;
                            });
                          }
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Color(0xFFE1306C),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 2,
                          ),
                          child: Text(
                            'Verify your identity',
                            style: GoogleFonts.roboto(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

              if (_showVerificationForm) ...[
                SizedBox(height: 20),

                // Email Field
                Text(
                  'Email Address',
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF262626),
                  ),
                ),
                SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    hintText: 'Enter your email',
                    prefixIcon: Icon(Icons.email_outlined, color: Colors.grey),
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!value.contains('@')) {
                      return 'Please enter a valid email';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 20),

                // Password Field
                Text(
                  'Password',
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF262626),
                  ),
                ),
                SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: 'Enter your password',
                    prefixIcon: Icon(Icons.lock_outline, color: Colors.grey),
                    filled: true,
                    fillColor: Colors.grey[50],
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 32),

                // Delete Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : () => _deleteAccount(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 2,
                    ),
                    child: _isLoading
                        ? SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.delete_forever, color: Colors.white),
                        SizedBox(width: 12),
                        Text(
                          "Permanently Delete Account",
                          style: GoogleFonts.roboto(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16),

                // Cancel Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      side: BorderSide(color: Colors.grey[300]!),
                    ),
                    child: Text(
                      "Cancel",
                      style: GoogleFonts.roboto(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[600],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _warningItem(String text) {
    return Padding(
      padding: EdgeInsets.only(left: 8, bottom: 4),
      child: Row(
        children: [
          Icon(Icons.remove, size: 16, color: Colors.red),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: GoogleFonts.roboto(
                fontSize: 14,
                color: Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ========== HOME PAGE ==========
class HomePage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return _HomePageState();
  }
}

class _HomePageState extends State<HomePage> {
  final DataService _dataService = DataService();
  int _currentPage = 0;
  final List<Widget> _pages = [
    FeedPage(),
    ProfilePage(),
  ];
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUnreadCount();
  }

  Future<void> _loadUnreadCount() async {
    final count = await _dataService.getUnreadNotificationCount();
    setState(() {
      _unreadCount = count;
    });
  }

  @override
  Widget build(BuildContext ctx) {
    return Scaffold(
      appBar: AppBar(
        title: Text('FlutterGram'),
        centerTitle: true,
        actions: [
          Stack(
            children: [
              IconButton(
                icon: Icon(Icons.notifications_none),
                onPressed: () {
                  Navigator.pushNamed(ctx, 'notifications').then((_) {
                    _loadUnreadCount();
                  });
                },
              ),
              if (_unreadCount > 0)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    constraints: BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      '$_unreadCount',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'logout') {
                _logout(ctx);
              } else if (value == 'delete_account') {
                Navigator.pushNamed(ctx, 'deleteAccount');
              }
            },
            itemBuilder: (BuildContext context) {
              return [
                PopupMenuItem<String>(
                  value: 'logout',
                  child: Row(
                    children: [
                      Icon(Icons.logout, color: Color(0xFFE1306C)),
                      SizedBox(width: 8),
                      Text('Logout'),
                    ],
                  ),
                ),
                PopupMenuItem<String>(
                  value: 'delete_account',
                  child: Row(
                    children: [
                      Icon(Icons.delete_forever, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Delete Account'),
                    ],
                  ),
                ),
              ];
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _postImage,
        backgroundColor: Color(0xFFE1306C),
        child: Icon(Icons.add, color: Colors.white),
        elevation: 4,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _bottomNavigationBar(),
      body: _pages[_currentPage],
    );
  }

  Widget _bottomNavigationBar() {
    return BottomAppBar(
      shape: CircularNotchedRectangle(),
      child: Container(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: Icon(
                _currentPage == 0 ? Icons.home : Icons.home_outlined,
                size: 28,
                color: _currentPage == 0 ? Color(0xFFE1306C) : Colors.grey[600],
              ),
              onPressed: () {
                setState(() {
                  _currentPage = 0;
                });
              },
            ),
            SizedBox(width: 40),
            IconButton(
              icon: Icon(
                _currentPage == 1 ? Icons.person : Icons.person_outline,
                size: 28,
                color: _currentPage == 1 ? Color(0xFFE1306C) : Colors.grey[600],
              ),
              onPressed: () {
                setState(() {
                  _currentPage = 1;
                });
              },
            ),
          ],
        ),
      ),
    );
  }

  void _postImage() async {
    final ImagePicker _picker = ImagePicker();
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      showDialog(
        context: context,
        builder: (ctx) => PostDialog(imagePath: image.path),
      );
    }
  }

  void _logout(BuildContext ctx) {
    _dataService.logout();
    Navigator.pushNamedAndRemoveUntil(ctx, 'login', (route) => false);
  }
}

// ========== POST DIALOG ==========
class PostDialog extends StatefulWidget {
  final String imagePath;

  PostDialog({required this.imagePath});

  @override
  State<PostDialog> createState() => _PostDialogState();
}

class _PostDialogState extends State<PostDialog> {
  final TextEditingController _captionController = TextEditingController();
  final DataService _dataService = DataService();
  bool _isPosting = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(
        'New Post',
        style: GoogleFonts.roboto(
          fontWeight: FontWeight.bold,
          fontSize: 22,
          color: Color(0xFF262626),
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 200,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(
                  image: FileImage(File(widget.imagePath)),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            SizedBox(height: 20),
            TextField(
              controller: _captionController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Write a caption...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Color(0xFFE1306C), width: 2),
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: GoogleFonts.roboto(color: Colors.grey[600]),
          ),
        ),
        ElevatedButton(
          onPressed: _isPosting ? null : _sharePost,
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFFE1306C),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: _isPosting
              ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              color: Colors.white,
              strokeWidth: 2,
            ),
          )
              : Text(
            'Share',
            style: GoogleFonts.roboto(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _sharePost() async {
    setState(() {
      _isPosting = true;
    });

    final success = await _dataService.postImage(
      widget.imagePath,
      caption: _captionController.text,
    );

    setState(() {
      _isPosting = false;
    });

    if (success) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Post shared successfully!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to share post. Please try again.'),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    }
  }
}

// ========== FEED PAGE ==========
class FeedPage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return _FeedPageState();
  }
}

class _FeedPageState extends State<FeedPage> {
  final DataService _dataService = DataService();
  List<Map<String, dynamic>> _posts = [];
  Map<int, Map<String, dynamic>> _userCache = {};
  Map<int, int> _likeCounts = {};
  Map<int, bool> _likedStatus = {};
  Map<int, int> _commentCounts = {};
  bool _isLoading = true;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() {
      _isLoading = true;
    });

    _posts = await _dataService.getLatestPosts();

    for (var post in _posts) {
      final postId = post['id'] as int;
      final userId = post['user_id'] as int;

      if (!_userCache.containsKey(userId)) {
        final user = await _dataService.getUserDetails(userId);
        if (user != null) {
          _userCache[userId] = user;
        }
      }

      _likeCounts[postId] = await _dataService.getLikeCount(postId);
      _likedStatus[postId] = await _dataService.isPostLiked(postId);
      _commentCounts[postId] = await _dataService.getCommentCount(postId);
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _deletePost(int postId) async {
    final success = await _dataService.deletePost(postId);
    if (success) {
      setState(() {
        _posts.removeWhere((post) => post['id'] == postId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Post deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete post'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteDialog(int postId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Post'),
        content: Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deletePost(postId);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext ctx) {
    return RefreshIndicator(
      onRefresh: _loadPosts,
      color: Color(0xFFE1306C),
      child: _isLoading
          ? _shimmerLoader()
          : _posts.isEmpty
          ? _emptyState(ctx)
          : ListView.builder(
        controller: _scrollController,
        itemCount: _posts.length,
        itemBuilder: (context, index) {
          final post = _posts[index];
          final postId = post['id'] as int;
          final userId = post['user_id'] as int;
          final user = _userCache[userId];
          final currentUserId = _dataService.currentUser?['id'];

          return _postCard(ctx, post, user, postId, currentUserId);
        },
      ),
    );
  }

  Widget _shimmerLoader() {
    return ListView.builder(
      itemCount: 3,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: Colors.grey[300],
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 12,
                            width: 100,
                            color: Colors.grey[300],
                          ),
                          SizedBox(height: 4),
                          Container(
                            height: 10,
                            width: 60,
                            color: Colors.grey[300],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),
                Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      height: 24,
                      width: 24,
                      color: Colors.grey[300],
                    ),
                    SizedBox(width: 16),
                    Container(
                      height: 24,
                      width: 24,
                      color: Colors.grey[300],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState(BuildContext ctx) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.photo_library_outlined,
            size: 80,
            color: Colors.grey[300],
          ),
          SizedBox(height: 20),
          Text(
            'No posts yet',
            style: GoogleFonts.roboto(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[500],
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Be the first to share a moment!',
            style: GoogleFonts.roboto(
              fontSize: 14,
              color: Colors.grey[400],
            ),
          ),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              (ctx.findAncestorStateOfType<_HomePageState>())?._postImage();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFFE1306C),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Create Post',
              style: GoogleFonts.roboto(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _postCard(BuildContext ctx, Map<String, dynamic> post, Map<String, dynamic>? user, int postId, int? currentUserId) {
    final imagePath = post['image_path'] as String;
    final caption = post['caption'] as String? ?? '';
    final timestamp = DateTime.parse(post['timestamp'] as String);
    final isCurrentUserPost = post['user_id'] == currentUserId;

    return Container(
      margin: EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                GestureDetector(
                  onTap: user != null ? () {
                    Navigator.pushNamed(
                      ctx,
                      'userProfile',
                      arguments: {'userId': post['user_id']},
                    );
                  } : null,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Color(0xFFE1306C), width: 2),
                      image: user != null && user['image_path'] != null && user['image_path'].toString().isNotEmpty
                          ? DecorationImage(
                        image: FileImage(File(user['image_path'].toString())),
                        fit: BoxFit.cover,
                      )
                          : null,
                    ),
                    child: user == null || user['image_path'] == null || user['image_path'].toString().isEmpty
                        ? Center(
                      child: Icon(
                        Icons.person,
                        size: 20,
                        color: Colors.grey[500],
                      ),
                    )
                        : null,
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: user != null ? () {
                      Navigator.pushNamed(
                        ctx,
                        'userProfile',
                        arguments: {'userId': post['user_id']},
                      );
                    } : null,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user?['name'] ?? 'Unknown User',
                          style: GoogleFonts.roboto(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: Color(0xFF262626),
                          ),
                        ),
                        Text(
                          _formatDateTime(timestamp),
                          style: GoogleFonts.roboto(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isCurrentUserPost)
                  PopupMenuButton<String>(
                    icon: Icon(Icons.more_vert, color: Colors.grey[500]),
                    onSelected: (value) {
                      if (value == 'delete') {
                        _showDeleteDialog(postId);
                      }
                    },
                    itemBuilder: (BuildContext context) {
                      return [
                        PopupMenuItem<String>(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete, color: Colors.red),
                              SizedBox(width: 8),
                              Text('Delete Post'),
                            ],
                          ),
                        ),
                      ];
                    },
                  )
                else
                  IconButton(
                    icon: Icon(Icons.more_vert, color: Colors.grey[500]),
                    onPressed: () {},
                  ),
              ],
            ),
          ),

          // Image
          GestureDetector(
            onDoubleTap: () => _handleDoubleTap(postId),
            child: Container(
              height: 300,
              width: double.infinity,
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: FileImage(File(imagePath)),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),

          // Actions
          Padding(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    LikeButton(
                      size: 28,
                      isLiked: _likedStatus[postId] ?? false,
                      likeCount: _likeCounts[postId] ?? 0,
                      countBuilder: (count, isLiked, text) {
                        return Text(
                          text,
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: isLiked ? Color(0xFFE1306C) : Colors.grey[600],
                          ),
                        );
                      },
                      likeCountAnimationType: LikeCountAnimationType.part,
                      onTap: (isLiked) async {
                        if (isLiked) {
                          await _dataService.unlikePost(postId);
                          _likeCounts[postId] = (_likeCounts[postId] ?? 1) - 1;
                        } else {
                          await _dataService.likePost(postId);
                          _likeCounts[postId] = (_likeCounts[postId] ?? 0) + 1;
                        }
                        _likedStatus[postId] = !isLiked;
                        setState(() {});
                        return !isLiked;
                      },
                    ),
                    SizedBox(width: 16),
                    GestureDetector(
                      onTap: () => _viewComments(ctx, postId, post),
                      child: Row(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 26,
                            color: Colors.grey[600],
                          ),
                          SizedBox(width: 4),
                          Text(
                            '${_commentCounts[postId] ?? 0}',
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Caption
                if (caption.isNotEmpty) ...[
                  SizedBox(height: 8),
                  RichText(
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${user?['name']} ',
                          style: GoogleFonts.roboto(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                            color: Color(0xFF262626),
                          ),
                        ),
                        TextSpan(
                          text: caption,
                          style: GoogleFonts.roboto(
                            fontSize: 14,
                            color: Color(0xFF262626),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // View comments
                if ((_commentCounts[postId] ?? 0) > 0) ...[
                  SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => _viewComments(ctx, postId, post),
                    child: Text(
                      'View all ${_commentCounts[postId]} comments',
                      style: GoogleFonts.roboto(
                        fontSize: 14,
                        color: Colors.grey[500],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _handleDoubleTap(int postId) async {
    if (!(_likedStatus[postId] ?? false)) {
      await _dataService.likePost(postId);
      _likeCounts[postId] = (_likeCounts[postId] ?? 0) + 1;
      _likedStatus[postId] = true;
      setState(() {});

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Liked! ❤️'),
          backgroundColor: Color(0xFFE1306C),
          duration: Duration(milliseconds: 500),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );
    }
  }

  void _viewComments(BuildContext ctx, int postId, Map<String, dynamic> post) {
    Navigator.pushNamed(ctx, 'comments', arguments: {
      'postId': postId,
      'post': post,
    });
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()}y ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()}mo ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

// ========== COMMENTS PAGE ==========
class CommentsPage extends StatefulWidget {
  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage> {
  final DataService _dataService = DataService();
  final TextEditingController _commentController = TextEditingController();
  List<Map<String, dynamic>> _comments = [];
  Map<int, Map<String, dynamic>> _userCache = {};
  late int _postId;
  late Map<String, dynamic> _post;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)!.settings.arguments as Map;
      _postId = args['postId'];
      _post = args['post'];
      _loadComments();
    });
  }

  Future<void> _loadComments() async {
    setState(() {
      _isLoading = true;
    });

    _comments = await _dataService.getCommentsForPost(_postId);

    for (var comment in _comments) {
      final userId = comment['user_id'] as int;
      if (!_userCache.containsKey(userId)) {
        final user = await _dataService.getUserDetails(userId);
        if (user != null) {
          _userCache[userId] = user;
        }
      }
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _deleteComment(int commentId) async {
    final success = await _dataService.deleteComment(commentId, _postId);
    if (success) {
      setState(() {
        _comments.removeWhere((comment) => comment['id'] == commentId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Comment deleted'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete comment'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteCommentDialog(int commentId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Comment'),
        content: Text('Are you sure you want to delete this comment?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deleteComment(commentId);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = _dataService.currentUser?['id'];
    final postUserId = _post['user_id'];

    return Scaffold(
      appBar: AppBar(
        title: Text('Comments'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator(color: Color(0xFFE1306C)))
                : _comments.isEmpty
                ? _emptyCommentsState()
                : ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: _comments.length,
              itemBuilder: (context, index) {
                final comment = _comments[index];
                final user = _userCache[comment['user_id']];
                final canDelete = comment['user_id'] == currentUserId || postUserId == currentUserId;

                return _commentCard(comment, user, canDelete);
              },
            ),
          ),
          _commentInput(),
        ],
      ),
    );
  }

  Widget _emptyCommentsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.chat_bubble_outline,
            size: 80,
            color: Colors.grey[300],
          ),
          SizedBox(height: 20),
          Text(
            'No comments yet',
            style: GoogleFonts.roboto(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.grey[500],
            ),
          ),
          SizedBox(height: 10),
          Text(
            'Be the first to comment!',
            style: GoogleFonts.roboto(
              fontSize: 14,
              color: Colors.grey[400],
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentCard(Map<String, dynamic> comment, Map<String, dynamic>? user, bool canDelete) {
    final text = comment['text'] as String;
    final timestamp = DateTime.parse(comment['timestamp'] as String);
    final commentId = comment['id'] as int;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundImage: user != null && user['image_path'] != null && user['image_path'].toString().isNotEmpty
                ? FileImage(File(user['image_path'].toString()))
                : null,
            child: user == null || user['image_path'] == null || user['image_path'].toString().isEmpty
                ? Icon(Icons.person, size: 16, color: Colors.grey[500])
                : null,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(12),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            user?['name'] ?? 'Unknown User',
                            style: GoogleFonts.roboto(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                              color: Color(0xFF262626),
                            ),
                          ),
                          if (canDelete)
                            GestureDetector(
                              onTap: () => _showDeleteCommentDialog(commentId),
                              child: Icon(
                                Icons.delete_outline,
                                size: 16,
                                color: Colors.grey[500],
                              ),
                            ),
                        ],
                      ),
                      SizedBox(height: 4),
                      Text(
                        text,
                        style: GoogleFonts.roboto(
                          fontSize: 14,
                          color: Color(0xFF262626),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  _formatTime(timestamp),
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: Colors.grey[500],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _commentInput() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _commentController,
              decoration: InputDecoration(
                hintText: 'Add a comment...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[50],
                contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              ),
              maxLines: null,
            ),
          ),
          SizedBox(width: 12),
          GestureDetector(
            onTap: _postComment,
            child: Container(
              padding: EdgeInsets.all(12),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFE1306C),
              ),
              child: Icon(Icons.send, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _postComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final success = await _dataService.addComment(_postId, text);

    if (success) {
      _commentController.clear();
      _loadComments();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to post comment'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 0) {
      return DateFormat('MMM d').format(dateTime);
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }
}

// ========== PROFILE PAGE ==========
class ProfilePage extends StatefulWidget {
  @override
  State<StatefulWidget> createState() {
    return _ProfilePageState();
  }
}

class _ProfilePageState extends State<ProfilePage> {
  double? _deviceHeight, _deviceWidth;
  final DataService _dataService = DataService();
  List<Map<String, dynamic>> _userPosts = [];
  bool _isLoading = true;
  final ImagePicker _picker = ImagePicker();
  bool _isEditing = false;
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  String? _newImagePath;

  @override
  void initState() {
    super.initState();
    _loadUserPosts();
    _loadUserData();
  }

  Future<void> _loadUserPosts() async {
    setState(() {
      _isLoading = true;
    });
    _userPosts = await _dataService.getPostsForUser();
    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _deletePostFromGrid(int postId) async {
    final success = await _dataService.deletePost(postId);
    if (success) {
      setState(() {
        _userPosts.removeWhere((post) => post['id'] == postId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Post deleted successfully'),
          backgroundColor: Colors.green,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to delete post'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showDeleteDialog(int postId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete Post'),
        content: Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _deletePostFromGrid(postId);
            },
            child: Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }

  void _loadUserData() {
    final user = _dataService.currentUser;
    if (user != null) {
      _nameController.text = user['name'] ?? '';
      _bioController.text = user['bio'] ?? '';
    }
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _newImagePath = image.path;
      });
    }
  }

  Future<void> _saveProfile() async {
    final success = await _dataService.updateProfile(
      _nameController.text,
      _bioController.text,
      _newImagePath,
    );

    if (success) {
      setState(() {
        _isEditing = false;
        _newImagePath = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext ctx) {
    _deviceHeight = MediaQuery.of(ctx).size.height;
    _deviceWidth = MediaQuery.of(ctx).size.width;
    final user = _dataService.currentUser;

    return RefreshIndicator(
      onRefresh: _loadUserPosts,
      child: SingleChildScrollView(
        child: Column(
          children: [
            // Profile Header
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Profile Image
                      GestureDetector(
                        onTap: _isEditing ? _pickImage : null,
                        child: Stack(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Color(0xFFE1306C), width: 3),
                                image: _newImagePath != null
                                    ? DecorationImage(
                                  image: FileImage(File(_newImagePath!)),
                                  fit: BoxFit.cover,
                                )
                                    : user != null && user['image_path'] != null && user['image_path'].toString().isNotEmpty
                                    ? DecorationImage(
                                  image: FileImage(File(user['image_path'].toString())),
                                  fit: BoxFit.cover,
                                )
                                    : null,
                              ),
                              child: (user == null || user['image_path'] == null || user['image_path'].toString().isEmpty) && _newImagePath == null
                                  ? Center(
                                child: Icon(
                                  Icons.person,
                                  size: 40,
                                  color: Colors.grey[500],
                                ),
                              )
                                  : null,
                            ),
                            if (_isEditing)
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  padding: EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Color(0xFFE1306C),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: Icon(Icons.edit, color: Colors.white, size: 16),
                                ),
                              ),
                          ],
                        ),
                      ),

                      SizedBox(width: 20),

                      // Stats
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _statItem(_userPosts.length, 'Posts'),
                            FutureBuilder<int>(
                              future: _getTotalLikes(),
                              builder: (context, snapshot) {
                                return _statItem(snapshot.data ?? 0, 'Likes');
                              },
                            ),
                            FutureBuilder<int>(
                              future: _getTotalComments(),
                              builder: (context, snapshot) {
                                return _statItem(snapshot.data ?? 0, 'Comments');
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 20),

                  // User Info
                  if (_isEditing) ...[
                    TextField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        hintText: 'Name',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    TextField(
                      controller: _bioController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Bio',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _saveProfile,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFFE1306C),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Save',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _isEditing = false;
                                _newImagePath = null;
                                _loadUserData();
                              });
                            },
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text('Cancel'),
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?['name'] ?? 'User',
                            style: GoogleFonts.roboto(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF262626),
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            user?['bio'] ?? 'No bio yet',
                            style: GoogleFonts.roboto(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            user?['email'] ?? '',
                            style: GoogleFonts.roboto(
                              fontSize: 12,
                              color: Colors.grey[500],
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              setState(() {
                                _isEditing = true;
                              });
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Color(0xFFE1306C),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: Text(
                              'Edit Profile',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // Posts Grid
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Posts',
                    style: GoogleFonts.roboto(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF262626),
                    ),
                  ),
                  SizedBox(height: 12),
                  _isLoading
                      ? _shimmerGrid()
                      : _userPosts.isEmpty
                      ? _emptyPostsState()
                      : GridView.builder(
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 2,
                      mainAxisSpacing: 2,
                    ),
                    itemCount: _userPosts.length,
                    itemBuilder: (context, index) {
                      final post = _userPosts[index];
                      return _postGridItem(post);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statItem(int count, String label) {
    return Column(
      children: [
        Text(
          '$count',
          style: GoogleFonts.roboto(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF262626),
          ),
        ),
        Text(
          label,
          style: GoogleFonts.roboto(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }

  Widget _shimmerGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
      ),
      itemCount: 6,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            color: Colors.grey[300],
          ),
        );
      },
    );
  }

  Widget _emptyPostsState() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(
            Icons.photo_camera_outlined,
            size: 60,
            color: Colors.grey[300],
          ),
          SizedBox(height: 16),
          Text(
            'No posts yet',
            style: GoogleFonts.roboto(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.grey[500],
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Share your first moment!',
            style: GoogleFonts.roboto(
              fontSize: 14,
              color: Colors.grey[400],
            ),
          ),
        ],
      ),
    );
  }

  Widget _postGridItem(Map<String, dynamic> post) {
    return GestureDetector(
      onLongPress: () {
        _showDeleteDialog(post['id']);
      },
      onTap: () {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: Colors.transparent,
            content: Container(
              height: _deviceHeight! * 0.6,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                image: DecorationImage(
                  image: FileImage(File(post['image_path'].toString())),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Close'),
              ),
            ],
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: FileImage(File(post['image_path'].toString())),
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  Future<int> _getTotalLikes() async {
    int total = 0;
    for (var post in _userPosts) {
      total += await _dataService.getLikeCount(post['id']);
    }
    return total;
  }

  Future<int> _getTotalComments() async {
    int total = 0;
    for (var post in _userPosts) {
      total += await _dataService.getCommentCount(post['id']);
    }
    return total;
  }
}
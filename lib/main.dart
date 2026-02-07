// ignore_for_file: use_build_context_synchronously, deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_options.dart';

//////////////////////////////////////////////////////////////
// THEME CONFIG
//////////////////////////////////////////////////////////////

class AppTheme {
  static final lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    primarySwatch: Colors.blue,
    primaryColor: const Color(0xFF6366F1),
    scaffoldBackgroundColor: const Color(0xFFF8F9FA),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      backgroundColor: Color(0xFF6366F1),
      foregroundColor: Colors.white,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF6366F1),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFFE5E7EB)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF6366F1), width: 2),
      ),
    ),
  );

  static final darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    primarySwatch: Colors.blue,
    primaryColor: const Color(0xFF818CF8),
    scaffoldBackgroundColor: const Color(0xFF1F2937),
    appBarTheme: const AppBarTheme(
      elevation: 0,
      backgroundColor: Color(0xFF111827),
      foregroundColor: Colors.white,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF818CF8),
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 2,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF374151),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF4B5563)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF818CF8), width: 2),
      ),
    ),
  );
}

//////////////////////////////////////////////////////////////
// MAIN
//////////////////////////////////////////////////////////////

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

//////////////////////////////////////////////////////////////
// APP ROOT (AUTH + DARK MODE)
//////////////////////////////////////////////////////////////

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool dark = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,

      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (_, snap) {
          if (snap.hasData) {
            return HomeScreen(
              toggleTheme: () {
                setState(() => dark = !dark);
              },
            );
          }
          return const LoginScreen();
        },
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// LOGIN
//////////////////////////////////////////////////////////////

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final pass = TextEditingController();
  bool login = true;
  bool isLoading = false;
  bool rememberMe = false;
  String selectedCountry = 'Sweden';
  final List<String> countries = [
    'Sweden',
    'United States',
    'United Kingdom',
    'Norway',
    'Denmark',
    'India',
    'Germany',
    'France',
    'Spain',
    'Netherlands',
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedCredentials();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      rememberMe = prefs.getBool('rememberMe') ?? false;
      selectedCountry = prefs.getString('savedCountry') ?? selectedCountry;
      if (rememberMe) {
        email.text = prefs.getString('savedEmail') ?? '';
        pass.text = prefs.getString('savedPassword') ?? '';
      }
    });
  }

  Future<void> _saveCredentials(String emailValue, String passwordValue) async {
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setBool('rememberMe', true);
      await prefs.setString('savedEmail', emailValue);
      await prefs.setString('savedPassword', passwordValue);
      await prefs.setString('savedCountry', selectedCountry);
    } else {
      await prefs.setBool('rememberMe', false);
      await prefs.remove('savedEmail');
      await prefs.remove('savedPassword');
      await prefs.remove('savedCountry');
    }
  }

  Future submit() async {
    try {
      setState(() => isLoading = true);
      if (login) {
        final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email.text,
          password: pass.text,
        );

        // try to load user profile (country)
        if (cred.user != null) {
          final doc = await FirebaseFirestore.instance
              .collection('users')
              .doc(cred.user!.uid)
              .get();
          if (doc.exists) {
            final country = doc.data()?['country'] as String?;
            if (country != null && country.isNotEmpty) {
              selectedCountry = country;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('savedCountry', selectedCountry);
            }
          }
        }

        // Save credentials only after successful login
        await _saveCredentials(email.text, pass.text);
      } else {
        final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email.text,
          password: pass.text,
        );

        // create user profile with country
        if (cred.user != null) {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(cred.user!.uid)
              .set({
                'email': email.text,
                'country': selectedCountry,
                'createdAt': FieldValue.serverTimestamp(),
              });
        }

        // Save credentials for sign up as well
        await _saveCredentials(email.text, pass.text);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: ${e.toString()}")));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (email.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter your email address")),
      );
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.text);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Password reset email sent! Check your inbox."),
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: ${e.toString()}")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final padding = isMobile ? 20.0 : 40.0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Theme.of(context).primaryColor.withOpacity(0.05),
              Theme.of(context).primaryColor.withOpacity(0.02),
            ],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.all(padding),
              child: SizedBox(
                width: isMobile ? double.infinity : 450,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // ANIMATED HEADER
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Theme.of(context).primaryColor,
                            Theme.of(context).primaryColor.withOpacity(0.6),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(30),
                        boxShadow: [
                          BoxShadow(
                            color: Theme.of(
                              context,
                            ).primaryColor.withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.school_rounded,
                        size: 50,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // TITLE
                    Text(
                      "Student Marketplace",
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold, fontSize: 28),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      login
                          ? "Welcome back, let's connect!"
                          : "Join our community today",
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.grey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // FORM CONTAINER
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 20,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          // EMAIL FIELD
                          TextField(
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: "Email Address",
                              prefixIcon: const Icon(
                                Icons.email_outlined,
                                size: 22,
                              ),
                              hintText: "your@email.com",
                            ),
                          ),
                          const SizedBox(height: 20),

                          // PASSWORD FIELD
                          TextField(
                            controller: pass,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: "Password",
                              prefixIcon: const Icon(
                                Icons.lock_outlined,
                                size: 22,
                              ),
                              hintText: "••••••••",
                            ),
                          ),
                          const SizedBox(height: 16),

                          // COUNTRY SELECTION (only for sign up)
                          if (!login)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Select your country',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: Theme.of(
                                      context,
                                    ).inputDecorationTheme.fillColor,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFE5E7EB),
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: DropdownButton<String>(
                                    value: selectedCountry,
                                    isExpanded: true,
                                    underline: const SizedBox(),
                                    items: countries
                                        .map(
                                          (c) => DropdownMenuItem(
                                            value: c,
                                            child: Text(c),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => selectedCountry = v!),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),

                          // REMEMBER ME + FORGOT PASSWORD
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Checkbox(
                                    value: rememberMe,
                                    onChanged: (value) {
                                      setState(
                                        () => rememberMe = value ?? false,
                                      );
                                    },
                                    activeColor: Theme.of(context).primaryColor,
                                  ),
                                  Text(
                                    "Remember me",
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                              if (login)
                                TextButton(
                                  onPressed: _resetPassword,
                                  child: Text(
                                    "Forgot Password?",
                                    style: TextStyle(
                                      color: Theme.of(context).primaryColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 24),

                          // SUBMIT BUTTON
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: isLoading ? null : submit,
                              child: isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor: AlwaysStoppedAnimation(
                                          Colors.white,
                                        ),
                                      ),
                                    )
                                  : Text(
                                      login ? "Login" : "Sign Up",
                                      style: const TextStyle(fontSize: 16),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // TOGGLE BUTTON
                    RichText(
                      text: TextSpan(
                        text: login
                            ? "Don't have an account? "
                            : "Already have an account? ",
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                        children: [
                          TextSpan(
                            text: login ? "Sign Up" : "Login",
                            style: TextStyle(
                              color: Theme.of(context).primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                            recognizer: TapGestureRecognizer()
                              ..onTap = () => setState(() => login = !login),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    email.dispose();
    pass.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }
}

//////////////////////////////////////////////////////////////
// HOME SCREEN
//////////////////////////////////////////////////////////////

class HomeScreen extends StatefulWidget {
  final VoidCallback toggleTheme;
  const HomeScreen({super.key, required this.toggleTheme});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final db = FirebaseFirestore.instance;

  String userCountry = '';
  String search = "";
  String category = "All";
  String sort = "Newest";

  List<Map<String, dynamic>> cart = [];

  @override
  void initState() {
    super.initState();
    _loadUserCountry();
  }

  Future<void> _loadUserCountry() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await db.collection('users').doc(user.uid).get();
      if (doc.exists) {
        setState(() {
          userCountry = (doc.data()?['country'] ?? '').toString();
        });
        return;
      }
    }

    final prefs = await SharedPreferences.getInstance();
    setState(() => userCountry = prefs.getString('savedCountry') ?? '');
  }

  String currencySymbolForCountry(String? country) {
    final map = {
      'Sweden': 'kr',
      'United States': r'$',
      'United Kingdom': '£',
      'Norway': 'kr',
      'Denmark': 'kr',
      'India': '₹',
      'Germany': '€',
      'France': '€',
      'Spain': '€',
      'Netherlands': '€',
    };
    return map[country] ?? 'kr';
  }

  ////////////////////////////////////////////////////////////
  // ADD PRODUCT
  ////////////////////////////////////////////////////////////

  Future addProduct(
    String name,
    String price,
    String? image,
    String cat,
    String country,
  ) async {
    await db.collection("products").add({
      "name": name,
      "price": price,
      "image": image,
      "category": cat,
      "country": country,
      "createdAt": FieldValue.serverTimestamp(),
    });
  }

  double priceOf(dynamic p) =>
      p == null ? 0 : double.tryParse((p as String).replaceAll(" kr", "")) ?? 0;

  ////////////////////////////////////////////////////////////
  // UI
  ////////////////////////////////////////////////////////////

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;
    final gridColumns = isMobile
        ? 2
        : (MediaQuery.of(context).size.width < 1200 ? 3 : 4);
    final searchPadding = isMobile ? 12.0 : 20.0;

    return Scaffold(
      appBar: AppBar(
        elevation: 4,
        title: const Text(
          "Student Marketplace",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.shopping_cart),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CartScreen(
                        items: cart,
                        currencySymbol: currencySymbolForCountry(userCountry),
                      ),
                    ),
                  );
                },
                tooltip: "View cart",
              ),
              if (cart.isNotEmpty)
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    child: Text(
                      cart.length.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
            ],
          ),
          IconButton(
            icon: const Icon(Icons.dark_mode),
            onPressed: widget.toggleTheme,
            tooltip: "Toggle theme",
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
            tooltip: "Logout",
          ),
        ],
      ),

      ////////////////////////////////////////////////////////////
      // BODY
      ////////////////////////////////////////////////////////////
      body: Column(
        children: [
          /// SEARCH
          Padding(
            padding: EdgeInsets.all(searchPadding),
            child: TextField(
              decoration: InputDecoration(
                labelText: "Search products...",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: search.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () => setState(() => search = ""),
                      )
                    : null,
              ),
              onChanged: (v) => setState(() => search = v.toLowerCase()),
            ),
          ),

          /// CATEGORY + SORT (Responsive Row)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: searchPadding),
              child: Row(
                children: [
                  Chip(
                    label: const Text("Category:"),
                    backgroundColor: Colors.transparent,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButton(
                      value: category,
                      underline: const SizedBox(),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      items: ["All", "Books", "Electronics", "Furniture"]
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => category = v!),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Chip(
                    label: const Text("Sort:"),
                    backgroundColor: Colors.transparent,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: DropdownButton(
                      value: sort,
                      underline: const SizedBox(),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      items: ["Newest", "Price Low", "Price High"]
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => sort = v!),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          ////////////////////////////////////////////////////////////
          // GRID
          ////////////////////////////////////////////////////////////
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: db.collection("products").snapshots(),
              builder: (_, snap) {
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                var docs = snap.data!.docs
                    .map((e) => e.data() as Map<String, dynamic>)
                    .toList();

                docs = docs
                    .where((d) => d["name"].toLowerCase().contains(search))
                    .toList();

                if (category != "All") {
                  docs = docs.where((d) => d["category"] == category).toList();
                }

                if (sort == "Price Low") {
                  docs.sort(
                    (a, b) =>
                        priceOf(a["price"]).compareTo(priceOf(b["price"])),
                  );
                }
                if (sort == "Price High") {
                  docs.sort(
                    (a, b) =>
                        priceOf(b["price"]).compareTo(priceOf(a["price"])),
                  );
                }

                // prioritize nearby products (same country)
                if (userCountry.isNotEmpty) {
                  final local = docs
                      .where(
                        (d) => (d['country'] ?? '').toString() == userCountry,
                      )
                      .toList();
                  final other = docs
                      .where(
                        (d) => (d['country'] ?? '').toString() != userCountry,
                      )
                      .toList();
                  docs = [...local, ...other];
                }

                final currencySymbol = currencySymbolForCountry(userCountry);

                if (docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 64,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No products found",
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(color: Colors.grey),
                        ),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: EdgeInsets.all(searchPadding),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: gridColumns,
                    childAspectRatio: 0.75,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final item = docs[i];

                    final priceLabel =
                        '$currencySymbol${priceOf(item["price"]).toStringAsFixed(2)}';

                    return ProductCard(
                      item: item,
                      priceLabel: priceLabel,
                      onAddToCart: () {
                        setState(() => cart.add(item));
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              "${item["name"] ?? "Item"} added to cart",
                            ),
                            duration: const Duration(seconds: 2),
                            behavior: SnackBarBehavior.floating,
                            margin: const EdgeInsets.all(8),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      ////////////////////////////////////////////////////////////
      // ADD BUTTON
      ////////////////////////////////////////////////////////////
      floatingActionButton: FloatingActionButton(
        elevation: 4,
        child: const Icon(Icons.add),
        onPressed: () async {
          final r = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddItemScreen(initialCountry: userCountry),
            ),
          );
          if (r != null) {
            await addProduct(
              r["name"],
              r["price"],
              r["image"],
              r["category"],
              r["country"] ?? userCountry,
            );
          }
        },
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// PRODUCT CARD WIDGET
//////////////////////////////////////////////////////////////

class ProductCard extends StatefulWidget {
  final Map<String, dynamic> item;
  final String priceLabel;
  final VoidCallback onAddToCart;

  const ProductCard({
    super.key,
    required this.item,
    required this.priceLabel,
    required this.onAddToCart,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapCancel: () => _controller.reverse(),
      onTapUp: (_) => _controller.reverse(),
      child: ScaleTransition(
        scale: Tween(begin: 1.0, end: 0.98).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
        ),
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Colors.white, Colors.grey.shade50],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // IMAGE
                Expanded(
                  flex: 3,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                    ),
                    child: widget.item["image"] != null
                        ? ClipRRect(
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                            ),
                            child: Image.network(
                              widget.item["image"],
                              fit: BoxFit.cover,
                              loadingBuilder: (context, child, progress) {
                                return progress == null
                                    ? child
                                    : const Center(
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      );
                              },
                              errorBuilder: (context, error, stackTrace) {
                                return const Center(
                                  child: Icon(
                                    Icons.image_not_supported,
                                    size: 32,
                                  ),
                                );
                              },
                            ),
                          )
                        : const Center(
                            child: Icon(
                              Icons.shopping_bag,
                              size: 40,
                              color: Colors.grey,
                            ),
                          ),
                  ),
                ),

                // INFO
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // NAME
                        Flexible(
                          child: Text(
                            widget.item["name"]?.toString() ?? "Unknown",
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 4),

                        // CATEGORY
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            widget.item["category"]?.toString() ?? "Other",
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(
                                  color: Theme.of(context).primaryColor,
                                ),
                          ),
                        ),
                        const Spacer(),

                        // PRICE AND BUTTON
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              widget.priceLabel,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: Theme.of(context).primaryColor,
                                  ),
                            ),
                            SizedBox(
                              height: 32,
                              width: 32,
                              child: IconButton(
                                padding: EdgeInsets.zero,
                                icon: const Icon(
                                  Icons.add_shopping_cart,
                                  size: 18,
                                ),
                                onPressed: widget.onAddToCart,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ADD ITEM (WEB SAFE IMAGE)
//////////////////////////////////////////////////////////////

class AddItemScreen extends StatefulWidget {
  final String? initialCountry;
  const AddItemScreen({super.key, this.initialCountry});

  @override
  State<AddItemScreen> createState() => _AddItemScreenState();
}

class _AddItemScreenState extends State<AddItemScreen> {
  final name = TextEditingController();
  final price = TextEditingController();

  Uint8List? imageBytes;
  String category = "Books";
  late String country;
  bool isLoading = false;

  Future pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x != null) {
      imageBytes = await x.readAsBytes();
      if (mounted) setState(() {});
    }
  }

  Future<String?> upload() async {
    if (imageBytes == null) return null;

    final ref = FirebaseStorage.instance.ref(
      "products/${DateTime.now().millisecondsSinceEpoch}.jpg",
    );

    await ref.putData(imageBytes!);
    return await ref.getDownloadURL();
  }

  @override
  void initState() {
    super.initState();
    country = widget.initialCountry != null && widget.initialCountry!.isNotEmpty
        ? widget.initialCountry!
        : 'Sweden';
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(title: const Text("Add New Item"), elevation: 4),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(isMobile ? 16.0 : 32.0),
          child: Center(
            child: SizedBox(
              width: isMobile ? double.infinity : 500,
              child: Column(
                children: [
                  // IMAGE PICKER
                  Container(
                    width: double.infinity,
                    height: 250,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).primaryColor.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    child: imageBytes != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.memory(imageBytes!, fit: BoxFit.cover),
                          )
                        : InkWell(
                            onTap: pick,
                            borderRadius: BorderRadius.circular(16),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.cloud_upload_outlined,
                                  size: 64,
                                  color: Theme.of(context).primaryColor,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  "Tap to select an image",
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  "JPG, PNG, GIF up to 10MB",
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: 20),

                  // CHANGE IMAGE BUTTON (if image selected)
                  if (imageBytes != null)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.edit),
                        label: const Text("Change Image"),
                        onPressed: pick,
                      ),
                    ),
                  if (imageBytes != null) const SizedBox(height: 20),

                  // NAME FIELD
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(
                      labelText: "Product Name",
                      prefixIcon: Icon(Icons.label_outlined),
                      hintText: "Enter product name",
                    ),
                  ),
                  const SizedBox(height: 16),

                  // PRICE FIELD
                  TextField(
                    controller: price,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: "Price",
                      prefixIcon: Icon(Icons.attach_money),
                      hintText: "Enter price",
                      suffixText: "kr",
                    ),
                  ),
                  const SizedBox(height: 16),

                  // CATEGORY FIELD
                  Container(
                    decoration: BoxDecoration(
                      color:
                          Theme.of(context).inputDecorationTheme.fillColor ??
                          Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: DropdownButton(
                      value: category,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items: ["Books", "Electronics", "Furniture"]
                          .map(
                            (e) => DropdownMenuItem(value: e, child: Text(e)),
                          )
                          .toList(),
                      onChanged: (v) => setState(() => category = v!),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // COUNTRY (product origin)
                  Container(
                    decoration: BoxDecoration(
                      color:
                          Theme.of(context).inputDecorationTheme.fillColor ??
                          Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: DropdownButton(
                      value: country,
                      isExpanded: true,
                      underline: const SizedBox(),
                      items:
                          [
                                'Sweden',
                                'United States',
                                'United Kingdom',
                                'Norway',
                                'Denmark',
                                'India',
                                'Germany',
                                'France',
                                'Spain',
                                'Netherlands',
                              ]
                              .map(
                                (e) =>
                                    DropdownMenuItem(value: e, child: Text(e)),
                              )
                              .toList(),
                      onChanged: (v) => setState(() => country = v!),
                    ),
                  ),
                  const SizedBox(height: 32),

                  // SAVE BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  Colors.white,
                                ),
                              ),
                            )
                          : const Icon(Icons.check),
                      label: Text(isLoading ? "Saving..." : "Save Product"),
                      onPressed: isLoading
                          ? null
                          : () async {
                              if (name.text.isEmpty || price.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text("Please fill all fields"),
                                  ),
                                );
                                return;
                              }

                              setState(() => isLoading = true);
                              try {
                                final url = await upload();

                                if (mounted) {
                                  Navigator.pop(context, {
                                    "name": name.text,
                                    "price": price.text,
                                    "image": url,
                                    "category": category,
                                    "country": country,
                                  });
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text("Error: $e")),
                                  );
                                }
                              } finally {
                                if (mounted) {
                                  setState(() => isLoading = false);
                                }
                              }
                            },
                    ),
                  ),
                  const SizedBox(height: 12),

                  // CANCEL BUTTON
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("Cancel"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    super.dispose();
  }
}

//////////////////////////////////////////////////////////////
// CART SCREEN
//////////////////////////////////////////////////////////////

class CartScreen extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final String currencySymbol;

  const CartScreen({
    super.key,
    required this.items,
    required this.currencySymbol,
  });

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late List<Map<String, dynamic>> cartItems;

  @override
  void initState() {
    super.initState();
    cartItems = List.from(widget.items);
  }

  double calculateTotal() {
    double total = 0;
    for (var item in cartItems) {
      final raw = (item["price"] as String?) ?? "0";
      final priceStr = raw.replaceAll(RegExp(r'[^0-9\.]'), '');
      total += double.tryParse(priceStr) ?? 0;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(elevation: 4, title: const Text("Shopping Cart")),
      body: cartItems.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 80,
                    color: Colors.grey.shade300,
                  ),
                  const SizedBox(height: 20),
                  Text(
                    "Your cart is empty",
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: Colors.grey),
                  ),
                  const SizedBox(height: 30),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Continue Shopping"),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: cartItems.length,
                    itemBuilder: (_, index) {
                      final item = cartItems[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              // IMAGE
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: item["image"] != null
                                    ? Image.network(
                                        item["image"],
                                        width: 80,
                                        height: 80,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        width: 80,
                                        height: 80,
                                        color: Colors.grey.shade200,
                                        child: const Icon(
                                          Icons.shopping_bag,
                                          color: Colors.grey,
                                        ),
                                      ),
                              ),
                              const SizedBox(width: 16),
                              // DETAILS
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item["name"] ?? "Unknown",
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item["category"] ?? "uncategorized",
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(color: Colors.grey),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      item["price"] ?? "N/A",
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                            color: Theme.of(
                                              context,
                                            ).primaryColor,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              // REMOVE BUTTON
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  setState(() {
                                    cartItems.removeAt(index);
                                  });
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Item removed"),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                // TOTAL AND CHECKOUT
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withOpacity(0.05),
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).primaryColor.withOpacity(0.2),
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Total:",
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            "${widget.currencySymbol}${calculateTotal().toStringAsFixed(2)}",
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Theme.of(context).primaryColor,
                                ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PaymentSelectionScreen(
                                  cartTotal: calculateTotal(),
                                  currencySymbol: widget.currencySymbol,
                                ),
                              ),
                            );
                          },
                          child: const Text("Proceed to Checkout"),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("Continue Shopping"),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
//////////////////////////////////////////////////////////////
// PAYMENT SELECTION SCREEN
//////////////////////////////////////////////////////////////

class PaymentSelectionScreen extends StatelessWidget {
  final double cartTotal;
  final String currencySymbol;

  const PaymentSelectionScreen({
    super.key,
    required this.cartTotal,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final paymentMethods = [
      {
        'name': 'eSewa',
        'icon': Icons.account_balance_wallet,
        'color': Colors.green,
      },
      {'name': 'UPI', 'icon': Icons.phonelink_setup, 'color': Colors.blue},
      {
        'name': 'Mobile Pay',
        'icon': Icons.phone_android,
        'color': Colors.purple,
      },
      {'name': 'Visa Card', 'icon': Icons.credit_card, 'color': Colors.red},
      {'name': 'Mastercard', 'icon': Icons.credit_card, 'color': Colors.orange},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Payment Method'), elevation: 4),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ORDER SUMMARY
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order Total',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '$currencySymbol${cartTotal.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Select Payment Method',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              // PAYMENT METHODS GRID
              ...paymentMethods
                  .map(
                    (method) => _PaymentMethodCard(
                      name: method['name'] as String,
                      icon: method['icon'] as IconData,
                      color: method['color'] as Color,
                      cartTotal: cartTotal,
                      currencySymbol: currencySymbol,
                    ),
                  )
                  .toList(),
            ],
          ),
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// PAYMENT METHOD CARD
//////////////////////////////////////////////////////////////

class _PaymentMethodCard extends StatelessWidget {
  final String name;
  final IconData icon;
  final Color color;
  final double cartTotal;
  final String currencySymbol;

  const _PaymentMethodCard({
    required this.name,
    required this.icon,
    required this.color,
    required this.cartTotal,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Widget screen;
        switch (name) {
          case 'eSewa':
            screen = ESewaPaymentScreen(
              amount: cartTotal,
              currencySymbol: currencySymbol,
            );
            break;
          case 'UPI':
            screen = UPIPaymentScreen(
              amount: cartTotal,
              currencySymbol: currencySymbol,
            );
            break;
          case 'Mobile Pay':
            screen = MobilePayPaymentScreen(
              amount: cartTotal,
              currencySymbol: currencySymbol,
            );
            break;
          case 'Visa Card':
            screen = CardPaymentScreen(
              amount: cartTotal,
              currencySymbol: currencySymbol,
              cardType: 'Visa',
            );
            break;
          case 'Mastercard':
            screen = CardPaymentScreen(
              amount: cartTotal,
              currencySymbol: currencySymbol,
              cardType: 'Mastercard',
            );
            break;
          default:
            return;
        }
        Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
      },
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 32),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Secure payment',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios, color: Colors.grey, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

//////////////////////////////////////////////////////////////
// ESEWA PAYMENT SCREEN
//////////////////////////////////////////////////////////////

class ESewaPaymentScreen extends StatefulWidget {
  final double amount;
  final String currencySymbol;

  const ESewaPaymentScreen({
    super.key,
    required this.amount,
    required this.currencySymbol,
  });

  @override
  State<ESewaPaymentScreen> createState() => _ESewaPaymentScreenState();
}

class _ESewaPaymentScreenState extends State<ESewaPaymentScreen> {
  final phoneController = TextEditingController();
  bool isProcessing = false;

  Future<void> _processPayment() async {
    if (phoneController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your eSewa phone number')),
      );
      return;
    }

    setState(() => isProcessing = true);
    await Future.delayed(const Duration(seconds: 2));
    setState(() => isProcessing = false);

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Payment Successful'),
          content: Text(
            'Amount: ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}\nPhone: ${phoneController.text}',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.popUntil(context, (route) => route.isFirst),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('eSewa Payment'), elevation: 4),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'eSewa Payment',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Amount: ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Phone Number',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hintText: '9800000000',
                  prefixIcon: const Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isProcessing ? null : _processPayment,
                  child: isProcessing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text('Pay Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    phoneController.dispose();
    super.dispose();
  }
}

//////////////////////////////////////////////////////////////
// UPI PAYMENT SCREEN
//////////////////////////////////////////////////////////////

class UPIPaymentScreen extends StatefulWidget {
  final double amount;
  final String currencySymbol;

  const UPIPaymentScreen({
    super.key,
    required this.amount,
    required this.currencySymbol,
  });

  @override
  State<UPIPaymentScreen> createState() => _UPIPaymentScreenState();
}

class _UPIPaymentScreenState extends State<UPIPaymentScreen> {
  final upiController = TextEditingController();
  bool isProcessing = false;

  Future<void> _processPayment() async {
    if (upiController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter your UPI ID')));
      return;
    }

    setState(() => isProcessing = true);
    await Future.delayed(const Duration(seconds: 2));
    setState(() => isProcessing = false);

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Payment Successful'),
          content: Text(
            'Amount: ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}\nUPI: ${upiController.text}',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.popUntil(context, (route) => route.isFirst),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('UPI Payment'), elevation: 4),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'UPI Payment',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Amount: ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text('UPI ID', style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 8),
              TextField(
                controller: upiController,
                keyboardType: TextInputType.emailAddress,
                decoration: InputDecoration(
                  hintText: 'yourname@upi',
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isProcessing ? null : _processPayment,
                  child: isProcessing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text('Pay Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    upiController.dispose();
    super.dispose();
  }
}

//////////////////////////////////////////////////////////////
// MOBILE PAY PAYMENT SCREEN
//////////////////////////////////////////////////////////////

class MobilePayPaymentScreen extends StatefulWidget {
  final double amount;
  final String currencySymbol;

  const MobilePayPaymentScreen({
    super.key,
    required this.amount,
    required this.currencySymbol,
  });

  @override
  State<MobilePayPaymentScreen> createState() => _MobilePayPaymentScreenState();
}

class _MobilePayPaymentScreenState extends State<MobilePayPaymentScreen> {
  final phoneController = TextEditingController();
  bool isProcessing = false;

  Future<void> _processPayment() async {
    if (phoneController.text.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter your phone number')));
      return;
    }

    setState(() => isProcessing = true);
    await Future.delayed(const Duration(seconds: 2));
    setState(() => isProcessing = false);

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Payment Successful'),
          content: Text(
            'Amount: ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}\nPhone: ${phoneController.text}',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.popUntil(context, (route) => route.isFirst),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mobile Pay Payment'), elevation: 4),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.purple.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mobile Pay Payment',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Amount: ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Phone Number',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hintText: '+45 12345678',
                  prefixIcon: const Icon(Icons.phone),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isProcessing ? null : _processPayment,
                  child: isProcessing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text('Pay Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    phoneController.dispose();
    super.dispose();
  }
}

//////////////////////////////////////////////////////////////
// CARD PAYMENT SCREEN (VISA & MASTERCARD)
//////////////////////////////////////////////////////////////

class CardPaymentScreen extends StatefulWidget {
  final double amount;
  final String currencySymbol;
  final String cardType;

  const CardPaymentScreen({
    super.key,
    required this.amount,
    required this.currencySymbol,
    required this.cardType,
  });

  @override
  State<CardPaymentScreen> createState() => _CardPaymentScreenState();
}

class _CardPaymentScreenState extends State<CardPaymentScreen> {
  final cardNumberController = TextEditingController();
  final expiryController = TextEditingController();
  final cvvController = TextEditingController();
  final nameController = TextEditingController();
  bool isProcessing = false;

  Future<void> _processPayment() async {
    if (cardNumberController.text.isEmpty ||
        expiryController.text.isEmpty ||
        cvvController.text.isEmpty ||
        nameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all card details')),
      );
      return;
    }

    setState(() => isProcessing = true);
    await Future.delayed(const Duration(seconds: 2));
    setState(() => isProcessing = false);

    if (mounted) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Payment Successful'),
          content: Text(
            'Amount: ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}\nCard: ${widget.cardType}\nHolder: ${nameController.text}',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.popUntil(context, (route) => route.isFirst),
              child: const Text('Done'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('${widget.cardType} Payment'), elevation: 4),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.cardType} Payment',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Amount: ${widget.currencySymbol}${widget.amount.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Cardholder Name',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  hintText: 'John Doe',
                  prefixIcon: const Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Card Number',
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 8),
              TextField(
                controller: cardNumberController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: '1234 5678 9012 3456',
                  prefixIcon: const Icon(Icons.credit_card),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Expiry Date',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: expiryController,
                          keyboardType: TextInputType.datetime,
                          decoration: InputDecoration(
                            hintText: 'MM/YY',
                            prefixIcon: const Icon(Icons.calendar_today),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CVV',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: cvvController,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            hintText: '123',
                            prefixIcon: const Icon(Icons.security),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: isProcessing ? null : _processPayment,
                  child: isProcessing
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text('Pay Now'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    cardNumberController.dispose();
    expiryController.dispose();
    cvvController.dispose();
    nameController.dispose();
    super.dispose();
  }
}

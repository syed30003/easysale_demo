import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/Services/CommonService.dart';
import 'package:pos/Services/toastService.dart';
import 'package:sqflite/sqflite.dart';
import 'package:provider/provider.dart';

import '../Providers/HomeProvider.dart';
import '../main.dart';
class CartDatabaseHelper {
  static final CartDatabaseHelper instance = CartDatabaseHelper._init();
  static Database? _database;

  CartDatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }
  Future<Database> _initDB() async {
    final dbPath = await getDatabasesPath();
    final path = '$dbPath/cart.db';
    return await openDatabase(
      path,
      version: 6, // 🔼 Increment version to trigger schema update
      onCreate: (db, version) async {
        await _createTables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        // ✅ From older versions to version 5
        if (oldVersion < 5) {
          await db.execute("ALTER TABLE cart_items ADD COLUMN quickSalePrice REAL DEFAULT 0.0");
          await db.execute("ALTER TABLE cart_items ADD COLUMN taxType TEXT DEFAULT ''");
        }

        // ✅ New upgrade: Add length and width
        if (oldVersion < 6) {
          await db.execute("ALTER TABLE cart_items ADD COLUMN length REAL DEFAULT NULL");
          await db.execute("ALTER TABLE cart_items ADD COLUMN width REAL DEFAULT NULL");
        }
      },
    );
  }


  // Future<Database> _initDB() async {
  //   final dbPath = await getDatabasesPath();
  //   final path = '$dbPath/cart.db';
  //
  //   return await openDatabase(
  //     path,
  //     version: 4, // Increment version to force upgrade
  //     onCreate: (db, version) async {
  //       await _createTables(db);
  //     },
  //     onUpgrade: (db, oldVersion, newVersion) async {
  //       // Drop existing tables if upgrading
  //       await db.execute('DROP TABLE IF EXISTS cart_items');
  //       await db.execute('DROP TABLE IF EXISTS hold_bills');
  //
  //       // Recreate tables
  //       await _createTables(db);
  //     },
  //   );
  // }

  // Future<Database> _initDB() async {
  //   final dbPath = await getDatabasesPath();
  //   final path = '$dbPath/cart.db';
  //
  //   return await openDatabase(
  //     path,
  //     version: 6, // Increment version to apply changes
  //     onCreate: (db, version) async {
  //       await _createTables(db);
  //     },
  //     onUpgrade: (db, oldVersion, newVersion) async {
  //       if (oldVersion < 5) {
  //         // Add new columns safely without losing data
  //         await db.execute(
  //             "ALTER TABLE cart_items ADD COLUMN quickSalePrice REAL DEFAULT 0.0");
  //         await db.execute(
  //             "ALTER TABLE cart_items ADD COLUMN taxType TEXT DEFAULT ''");
  //       }
  //
  //       if (oldVersion < 6) {
  //         // Add new columns for sqft
  //         await db.execute(
  //             'ALTER TABLE cart_items ADD COLUMN length REAL DEFAULT NULL');
  //         await db.execute(
  //             'ALTER TABLE cart_items ADD COLUMN width REAL DEFAULT NULL');
  //       }
  //     },
  //   );
  // }

  // Future<Database> _initDB() async {
  //   final dbPath = await getDatabasesPath();
  //   final path = '$dbPath/cart.db';
  //   return await openDatabase(
  //     path,
  //     version: 6, // Increment version to apply changes
  //     onCreate: (db, version) async {
  //       await _createTables(db);
  //     },
  //     onUpgrade: (db, oldVersion, newVersion) async {
  //       if (oldVersion < 5) {
  //         // Add new columns safely without losing data
  //         await db.execute("ALTER TABLE cart_items ADD COLUMN quickSalePrice REAL DEFAULT 0.0");
  //         await db.execute("ALTER TABLE cart_items ADD COLUMN taxType TEXT DEFAULT ''");
  //       }
  //       // onUpgrade: (db, oldVersion, newVersion) async {
  //         if (oldVersion < 6) {
  //           // Add new columns for sqft
  //           await db.execute('ALTER TABLE cart_items ADD COLUMN length REAL DEFAULT NULL');
  //           await db.execute('ALTER TABLE cart_items ADD COLUMN width REAL DEFAULT NULL');
  //         }
  //       // },
  //     },
  //   );
  // }

// Function to create tables
  Future<void> _createTables(Database db) async {
    // Create hold_bills table
    await db.execute('''
    CREATE TABLE hold_bills (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      bill_name TEXT,
      created_at TEXT DEFAULT CURRENT_TIMESTAMP
    )
  ''');

    // Create cart_items table with hold_bill_id
    await db.execute('''
    CREATE TABLE cart_items (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      hold_bill_id INTEGER, -- Links to hold_bills
      inventory_id INTEGER,
      item_id INTEGER,
      name TEXT,
      description TEXT,
      price REAL,
      tax_amount REAL,
      quantity REAL,
      stock INTEGER,
      itemImage TEXT,
      branch_id INTEGER,
      is_track_stock TEXT,
      mrp REAL DEFAULT 0.00,
      cost REAL DEFAULT 0.00,
      selling_price REAL DEFAULT 0.00,
      item_type TEXT CHECK(item_type IN ('regular', 'quick sale')),
      taxes TEXT,
      editablePrice TEXT,
      isEditPrice INTEGER,
      stockDataType TEXT,
      stockUnitId INTEGER,
      taxType TEXT,
      quickSalePrice REAL DEFAULT 0.00,
      length REAL DEFAULT NULL,   -- ✅ Added new column
      width REAL DEFAULT NULL,    -- ✅ Added new column
      status TEXT, -- Added status column
      FOREIGN KEY (hold_bill_id) REFERENCES hold_bills(id) ON DELETE CASCADE
    )
  ''');
  }






  static Future<int> saveCartItem(CartItemSql cartItem) async {
    final db = await instance.database;
    if (cartItem.isTrackStock == "Y") {
      if (cartItem.quantity > cartItem.stock!) {
        throw Exception("Insufficient stock.");
      }
    }
    // Calculate total tax percentage from the list of tax objects
    if(cartItem.taxesList !=null && cartItem.taxesList.isNotEmpty ) {
      if (cartItem.taxesList is! List) {
        throw Exception("Invalid taxes list format.");
      }

      // Calculate total tax percentage from the list of tax objects
      double totalTaxPercentage = cartItem.taxesList.fold(0.0, (sum, tax) {
        double taxPercentage = double.tryParse(tax['percentage'].toString()) ?? 0.0;
        return sum + taxPercentage;
      });

      // Calculate tax amount
      double newTaxAmount = (cartItem.price! * cartItem.quantity) * (totalTaxPercentage / 100);

      if(cartItem.itemType=="quick sale") {
        //   cartItem.price = (cartItem.price! - newTaxAmount)!;
        // }
        // if (cartItem.taxType == "Includes Tax") {
        //   // Tax Inclusive Calculation
        //   double basePrice = (cartItem.price! * 100) / (100 + totalTaxPercentage);
        //   basePrice = double.parse(basePrice.toStringAsFixed(2)); // Round to 2 decimals
        //
        //   double taxAmount = cartItem.price! - basePrice;
        //   taxAmount = double.parse(taxAmount.toStringAsFixed(2)); // Round to 2 decimals
        //
        //   cartItem.taxAmount = taxAmount;
        //   cartItem.price = basePrice; // Store base price for consistency
        // }
        if (cartItem.taxType == "Includes Tax") {
          // Calculate base price without tax
          double basePrice = (cartItem.quickSalePrice! * 100) / (100 + totalTaxPercentage);


          // Calculate tax amount
          double taxAmount = (cartItem.quickSalePrice! * cartItem.quantity ) - (basePrice * cartItem.quantity);

          // // Adjust for rounding errors (ensures base + tax = total price)
          // taxAmount = cartItem.price! - double.parse(basePrice.toStringAsFixed(2));

          // Round the final values
          cartItem.taxAmount = double.parse(taxAmount.toStringAsFixed(2));
          cartItem.price = double.parse(basePrice.toStringAsFixed(2));
          // print('price: ${cartItem.price?.toStringAsFixed(2)}');
          // Calculate tax amount

          newTaxAmount=double.parse(taxAmount.toStringAsFixed(2));
          // double taxAmount = cartItem.price! - basePrice;
          // print('basePrice: ${double.parse(cartItem.price!.toStringAsFixed(2))}');
          // print('texAmout: ${double.parse(cartItem.taxAmount!.toStringAsFixed(2))}');
        }



        else if (cartItem.taxType == "Without Tax") {
          // Tax Exclusive calculation
          cartItem.taxAmount = (cartItem.price! * totalTaxPercentage) / 100;
          newTaxAmount=((cartItem.price! * cartItem.quantity) * totalTaxPercentage) / 100;
        }
      }
      cartItem.taxAmount = newTaxAmount;
    }
    return await db.insert(
      'cart_items',
      cartItem.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
  static Future<int> updateCartItem(CartItemSql cartItem) async {
    // Validate stock if isTrackStock is "Y"
    if(cartItem.quantity ==0 || cartItem.quantity<0){
      await deleteCartItem(cartItem.id ?? 0);
      return cartItem.id ?? 0;
    }
    if (cartItem.isTrackStock == "Y") {
      if (cartItem.quantity > cartItem.stock!) {
        ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
          SnackBar(content: Text("Only ${cartItem.stock} items in stock!")),
        );
        throw Exception("Insufficient stock. Available: ${cartItem.stock}, Requested: ${cartItem.quantity}");
      }

    }

    // Ensure taxesList is a valid list before processing
    if (cartItem.taxesList is! List) {
      throw Exception("Invalid taxes list format.");
    }

    // Calculate total tax percentage from the list of tax objects
    double totalTaxPercentage = cartItem.taxesList.fold(0.0, (sum, tax) {
      double taxPercentage = double.tryParse(tax['percentage'].toString()) ?? 0.0;
      return sum + taxPercentage;
    });

    // Calculate tax amount
    double newTaxAmount = (cartItem.price! * cartItem.quantity) * (totalTaxPercentage / 100);
    if(cartItem.itemType=="quick sale") {
      //   cartItem.price = (cartItem.price! - newTaxAmount)!;
      // }
      // if (cartItem.taxType == "Includes Tax") {
      //   // Tax Inclusive Calculation
      //   double basePrice = (cartItem.price! * 100) / (100 + totalTaxPercentage);
      //   basePrice = double.parse(basePrice.toStringAsFixed(2)); // Round to 2 decimals
      //
      //   double taxAmount = cartItem.price! - basePrice;
      //   taxAmount = double.parse(taxAmount.toStringAsFixed(2)); // Round to 2 decimals
      //
      //   cartItem.taxAmount = taxAmount;
      //   cartItem.price = basePrice; // Store base price for consistency
      // }
      if (cartItem.taxType == "Includes Tax") {
        // Calculate base price without tax
        double basePrice = (cartItem.quickSalePrice! * 100) / (100 + totalTaxPercentage);


        // Calculate tax amount
        double taxAmount = (cartItem.quickSalePrice! * cartItem.quantity ) - (basePrice * cartItem.quantity);

        // // Adjust for rounding errors (ensures base + tax = total price)
        // taxAmount = cartItem.price! - double.parse(basePrice.toStringAsFixed(2));

        // Round the final values
        cartItem.taxAmount = double.parse(taxAmount.toStringAsFixed(2));
        cartItem.price = double.parse(basePrice.toStringAsFixed(2));
        // print('price: ${cartItem.price?.toStringAsFixed(2)}');
        // Calculate tax amount

        newTaxAmount=double.parse(taxAmount.toStringAsFixed(2));
        // double taxAmount = cartItem.price! - basePrice;
        // print('basePrice: ${double.parse(cartItem.price!.toStringAsFixed(2))}');
        // print('texAmout: ${double.parse(cartItem.taxAmount!.toStringAsFixed(2))}');
      }



      else if (cartItem.taxType == "Without Tax") {
        // Tax Exclusive calculation
        cartItem.taxAmount = (cartItem.price! * totalTaxPercentage) / 100;
        newTaxAmount=((cartItem.price! * cartItem.quantity) * totalTaxPercentage) / 100;
      }
    }

    String quantity ="";
    if(cartItem.itemType =="regular" ) {
      quantity = (cartItem.stockDataType == "integer")

          ? cartItem.quantity
          .round()
          .toString() // Round if stock_type is "integer"
          : (cartItem.quantity % 1 == 0)
          ? cartItem.quantity
          .toInt()
          .toString() // Remove decimal if it's a whole number

      // Commonservice.toTwoDecimal(cartItem.quantity.toString());
    : cartItem.quantity.toString();
    }

    else {
      quantity =  (cartItem.quantity == cartItem.quantity.toInt())
          ? cartItem.quantity.toInt().toString() // Remove decimal if it's a whole number
          // :  Commonservice.toTwoDecimal(cartItem.quantity.toString());
          : cartItem.quantity.toString();
    }
    quantity =  (cartItem.quantity == cartItem.quantity.toInt())
        ? cartItem.quantity.toInt().toString() // Remove decimal if it's a whole number
        // :  Commonservice.toTwoDecimal(cartItem.quantity.toString()) ;
    : cartItem.quantity.toString();
    // Create a new modified instance using copyWith
    CartItemSql updatedItem = cartItem.copyWith(taxAmount: newTaxAmount,quantity: num.tryParse(quantity));

    // Update database
    final db = await instance.database;
    return await db.update(
      'cart_items',
      updatedItem.toJson(),
      where: 'id = ?',
      whereArgs: [updatedItem.id],
    );
  }
  static Future<List<CartItemSql>> getCartItems() async {
    final db = await instance.database;
    final result = await db.query(
      'cart_items',
      where: 'status = ?',
      whereArgs: ['active'], // Adjust the condition based on your column type
    );
    return result.map((json) => CartItemSql.fromJson(json)).toList();
  }


  static List<Map<String, dynamic>> groupTaxes(List<Map<String, dynamic>> cartItems) {
    Map<String, double> taxMap = {};

    for (var item in cartItems) {
      double totalTaxAmount = (item['tax_amount'] ?? 0).toDouble();

      // Ensure taxes are parsed correctly
      List<dynamic> taxes = [];

      if (item['taxes'] != null) {
        try {
          taxes = item['taxes'] is String ? jsonDecode(item['taxes']) : item['taxes'];
          taxes ??= []; // Ensures taxes is an empty list if null
        } catch (e, errorStack) {
          if (kDebugMode) {
            print(errorStack);
            print("Error parsing tax JSON: $e");
          }
          taxes = []; // Assign an empty list in case of error
        }
      }


      // Calculate total percentage for distribution
      double totalPercentage = 0.0;
      for (var tax in taxes) {
        if (tax is Map<String, dynamic> && tax.containsKey('percentage')) {
          totalPercentage += double.tryParse(tax['percentage'].toString()) ?? 0.0;
        }
      }

      // Distribute tax amount based on percentage
      for (var tax in taxes) {
        if (tax is Map<String, dynamic> && tax.containsKey('tax_name') && tax.containsKey('percentage')) {
          String taxName = tax['tax_name'].toString().trim().toLowerCase();
          double taxPercentage = double.tryParse(tax['percentage'].toString()) ?? 0.0;

          // Calculate individual tax amount
          double individualTaxAmount = (totalPercentage > 0) ? (totalTaxAmount * (taxPercentage / totalPercentage)) : 0.0;

          // Accumulate tax amounts
          taxMap[taxName] = (taxMap[taxName] ?? 0) + individualTaxAmount;
        }
      }
    }

    // Convert the map to a list format
    return taxMap.entries
        .map((e) => {'tax_name': e.key, 'total_tax_amount': e.value})
        .toList();
  }

  static Future<CartItemSql?> getCartItemById(int id) async {
    final db = await instance.database;
    final result = await db.query(
      'cart_items',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (result.isNotEmpty) {
      return CartItemSql.fromJson(result.first);
    }
    return null;
  }
  static Future<CartItemSql?> getCartItemByItemId(int id) async {
    final db = await instance.database;
    final result = await db.query(
      'cart_items',
      where: 'item_id = ? AND status = ?',
      whereArgs: [id, 'active'], // Ensure 'Active'.tr matches your DB values
    );

    if (result.isNotEmpty) {
      return CartItemSql.fromJson(result.first);
    }
    return null;
  }



  static Future<int> deleteCartItem(int id) async {
    final db = await instance.database;
    return await db.delete(
      'cart_items',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> clearCart() async {
    final db = await instance.database;
    await db.delete('cart_items', where: "status = ?", whereArgs: ['active']);
  }

  static Future<int> holdBill(String billName) async {
    final db = await instance.database;

    // Step 1: Check if the bill already exists
    final existingBills = await db.query(
      'hold_bills',
      where: 'bill_name = ?',
      whereArgs: [billName],
    );

    // Step 2: If no existing bill with the same name, insert it
    if (existingBills.isEmpty) {
      final res = await db.insert(
        'hold_bills',
        {'bill_name': billName},
      );

      // Step 3: Update cart items to hold status if necessary
      // For example, marking items as "on hold"
      await _updateCartItemsForHoldStatus(res);

      // Step 4: Optionally, retrieve cart items associated with this hold bill
      await getCartItemsByHoldBill(res);

      return res;
    } else {
      // Bill with the same name already exists, return 0 or some other value indicating failure
      return 0;
    }
  }

// Function to update cart items with hold status
  static Future<void> _updateCartItemsForHoldStatus(int holdBillId) async {
    final db = await instance.database;

    await db.update(
      'cart_items',
      {
        'status': 'on_hold',
        'hold_bill_id': holdBillId,
      },
      where: 'status = ?',  // Ensure only active items are updated
      whereArgs: ['active'],
    );
  }


// Function to retrieve cart items by hold bill ID


  static Future<List<Map<String, dynamic>>> getHoldBills() async {
    final db = await instance.database;
    return await db.query('hold_bills');
  }
  static Future<List<CartItemSql>> getCartItemsByHoldBill(int holdBillId) async {
    final db = await instance.database;
    final result = await db.query(
      'cart_items',
      where: 'hold_bill_id = ?',
      whereArgs: [holdBillId],
    );
    return result.map((json) => CartItemSql.fromJson(json)).toList();
  }
  static Future<int> holdCartItem(int id) async {
    final db = await instance.database;

    return await db.update(
      'cart_items',
      {'status': 'on_hold'},  // Update the status to 'on_hold'
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  static Future<void> resumeHoldBill(int holdBillId) async {
    final db = await instance.database;
    // Step 1: Fetch items associated with the hold bill

    List<CartItemSql> items = await getCartItemsByHoldBill(holdBillId);
    // print(items.map((data){
    //   return data.toJson();
    // }));

    if (items.isEmpty) {
      // No items associated with this hold bill, return or handle this case
      return;
    }

    // Step 2: Update the items to set them as "active" (for example, change hold_status)
    for (var item in items) {
      // Update each item, setting `hold_status` to null or 'active' depending on your logic
      await db.update(
        'cart_items',
        {'status': 'active', 'hold_bill_id': null}, // Mark as active or remove hold
        where: 'id = ?',
        whereArgs: [item.id],
      );
    }
    await db.delete(
      'hold_bills',
      where: 'id = ?',
      whereArgs: [holdBillId],
    );

    // Optional Step: You can also re-insert or further process the items to add them to the active cart
    // if you need to specifically track them in a separate "active cart" table or session
    // For example, you can update their `cart_status` to active or directly insert them into a new active cart.

    // Add your logic to update the session or active cart as required.
  }

  static Future<int> deleteHoldBill(int holdBillId) async {
    final db = await instance.database;

    // Step 1: Delete associated cart items where hold_bill_id matches the provided holdBillId
    await db.delete(
      'cart_items',
      where: 'hold_bill_id = ?',
      whereArgs: [holdBillId],
    );

    // Step 2: Now delete the hold bill
    return await db.delete(
      'hold_bills',
      where: 'id = ?',
      whereArgs: [holdBillId],
    );
  }
  // Assuming 'instance' and 'database' are correctly defined elsewhere
// and kDebugMode is available.

  static Future<Map<String, double>> calculateCartTotals() async {
    final db = await instance.database;
    final result = await db.query(
      'cart_items',
      where: 'status = ?',
      whereArgs: ['active'], // Only calculate for active items
    );

    // --- Use CENTS/PAISA for precise accumulation ---
    int subTotalInCents = 0;
    int totalTaxInCents = 0;
    // ------------------------------------------------

    for (var item in result) {
      double itemPrice = (item['price'] as num?)?.toDouble() ?? 0.0;
      double itemQuantity = (item['quantity'] as num?)?.toDouble() ?? 0.0;
      double rawtaxAmount = (item['tax_amount'] as num?)?.toDouble() ?? 0.0;
      double singleTaxAmount = (itemQuantity > 0) ? rawtaxAmount / itemQuantity : 0.0;

      // 1. Convert the component values to Cents (int)
      int priceCents = (itemPrice * 100).round();
      int singleTaxCents = (singleTaxAmount * 100).round();
      // Use itemQuantity as is for multiplication to support decimal quantities
      double quantityValue = itemQuantity;

      // 2. Perform accumulation using integers
      subTotalInCents += (priceCents * quantityValue).round();
      totalTaxInCents += (singleTaxCents * quantityValue).round();


      if( kDebugMode) {
        print('Item Price: $itemPrice, Quantity: $quantityValue, Raw Tax: $rawtaxAmount');
        print('Accumulating Subtotal: ${(priceCents * quantityValue).round()} cents, Tax: ${(singleTaxCents * quantityValue).round()} cents');
      }
    }

    // 3. Convert final accumulated totals back to double (currency format)
    double subTotal = subTotalInCents / 100.0;
    double totalTaxAmount = totalTaxInCents / 100.0;

    // Ensure the currency values are fixed to two decimals
    subTotal = double.parse(subTotal.toStringAsFixed(2));
    totalTaxAmount = double.parse(totalTaxAmount.toStringAsFixed(2));

    // 4. Calculate Total Amount
    double totalAmount = subTotal + totalTaxAmount;
    totalAmount = double.parse(totalAmount.toStringAsFixed(2)); // Final fixed total before rounding

    // 5. Apply Rounding Logic (0.50 and above rounds up, below 0.50 rounds down)
    double decimalPart = totalAmount - totalAmount.floor();

    double roundedTotal = decimalPart >= 0.5 ? totalAmount.ceilToDouble() : totalAmount.floorToDouble();
    double roundingDifference = double.parse((roundedTotal - totalAmount).toStringAsFixed(2));

    // 6. Return Final Results
    return {
      'sub_total': subTotal,
      'tax_amount': totalTaxAmount,
      'total_amount_before_round': totalAmount,
      'total_amount': double.parse(roundedTotal.toStringAsFixed(2)),
      'rounding_difference': roundingDifference,
    };
  }
  // static Future<Map<String, double>> calculateCartTotals() async {
  //   final db = await instance.database;
  //   final result = await db.query(
  //     'cart_items',
  //     where: 'status = ?',
  //     whereArgs: ['active'], // Only calculate for active items
  //   );
  //
  //   double subTotal = 0.0;
  //   double totalTaxAmount = 0.0;
  //   double totalAmount = 0.0;
  //
  //   for (var item in result) {
  //     double itemPrice = (item['price'] as num?)?.toDouble() ?? 0.0;
  //     double itemQuantity = (item['quantity'] as num?)?.toDouble() ?? 0.0;
  //     double taxAmount = (item['tax_amount'] as num?)?.toDouble() ?? 0.0;
  //
  //     subTotal += (itemPrice * itemQuantity);
  //     totalTaxAmount += taxAmount;
  //   }
  //
  //   // Ensure values are rounded to two decimal places before further calculations
  //   subTotal = double.parse(subTotal.toStringAsFixed(2));
  //   totalTaxAmount = double.parse(totalTaxAmount.toStringAsFixed(2));
  //
  //   totalAmount = subTotal + totalTaxAmount;
  //   totalAmount = double.parse(totalAmount.toStringAsFixed(2)); // Ensure two decimal places
  //
  //   // Extract decimal part for rounding logic
  //   double decimalPart = totalAmount - totalAmount.floor();
  //
  //   // Apply rounding (0.50 and above rounds up, below 0.50 rounds down)
  //   double roundedTotal = decimalPart >= 0.5 ? totalAmount.ceilToDouble() : totalAmount.floorToDouble();
  //   double roundingDifference = double.parse((roundedTotal - totalAmount).toStringAsFixed(2));
  //
  //   return {
  //     'sub_total':double.parse(subTotal.toStringAsFixed(2)) ,
  //     'tax_amount': double.parse(totalTaxAmount.toStringAsFixed(2)) ,
  //     'total_amount_before_round':double.parse( totalAmount.toStringAsFixed(2)) ,
  //     'total_amount':double.parse( roundedTotal.toStringAsFixed(2)) ,
  //     'rounding_difference': double.parse(roundingDifference.toStringAsFixed(2)) , // Shows the adjustment made
  //   };
  // }


// static Future<Map<String, double>> calculateCartTotals() async {
//   final db = await instance.database;
//   final result = await db.query(
//     'cart_items',
//     where: 'status = ?',
//     whereArgs: ['active'], // Only calculate for active items
//   );
//
//   double subTotal = 0.0;
//   double totalTaxAmount = 0.0;
//   double totalAmount = 0.0;
//
//   for (var item in result) {
//     double itemPrice = item['price'] as double? ?? 0.0;
//     double itemQuantity = item['quantity'] as double? ?? 0.0;
//     double taxAmount = item['tax_amount'] as double? ?? 0.0;
//
//     subTotal += (itemPrice * itemQuantity);
//     totalTaxAmount += taxAmount;
//   }
//
//   totalAmount = subTotal + totalTaxAmount;
//
//   return {
//     'sub_total': subTotal,
//     'tax_amount': totalTaxAmount,
//     'total_amount': totalAmount,
//   };
// }

}




class MyCartNotifier extends ChangeNotifier {
  final CartDatabaseHelper _dbHelper = CartDatabaseHelper.instance;
  List<CartItemSql> _cartItems = [];
  Map<String, dynamic> calculatedBillDetails = {};
  double  salespaymentAmount = 0;
  double discountAmount =0;
  List<Map<String, dynamic>> _holdBills = [];
  List<CartItemSql> get cartItems => _cartItems;
  List<Map<String, dynamic>> get holdBills => _holdBills;
  List<Map<String, dynamic>> taxesList=[];

  /// Load cart items from the database
  Future<void> loadCartItems() async {
    _cartItems = await CartDatabaseHelper.getCartItems();
    calculatedBillDetails = await CartDatabaseHelper.calculateCartTotals();
    salespaymentAmount=calculatedBillDetails['total_amount_before_round'] - discountAmount;
    salespaymentAmount=roundNetAmount(salespaymentAmount);

    // discountAmount=0;
    final data2 = _cartItems.map((data) => data.toJson()).toList();
    taxesList = await CartDatabaseHelper.groupTaxes(data2);
    notifyListeners();
  }
  double roundNetAmount(double amount) {
    return amount % 1 >= 0.5 ? amount.ceilToDouble() : amount.floorToDouble();
  }
  Future<void> updateLatestItems() async {

    HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
    await homeNotifier.getAllInventoryList(null);

    // API empty-ஆ return பண்ணா (network issue / app resume) cart-ஐ touch பண்ணாம exit
    if (homeNotifier.CurrentAllProductItems.isEmpty) {
      await loadCartItems();
      return;
    }

    cartItems.forEach((data) async{
      // Check if the item exists in the inventory
      var item = homeNotifier.CurrentAllProductItems.firstWhere(
            (inventoryItem) => inventoryItem['item_id'] == data.itemId,
        orElse: () => {},
      );

      if(data.itemId !=null && (item.isEmpty)){
        await deleteCartItem(data.id!);
      }
      if (item.isNotEmpty) {
        double availableStock = double.parse(item['stock_quantity'].toString());
        num selectedQuantity = data.quantity;
      if(item['is_track_stock'] == "Y")
        // **Stock Adjustment Logic**
          {
          if (availableStock == 0) {
            selectedQuantity = 0; // If stock is 0, set quantity to 0
          } else if (selectedQuantity > availableStock) {
            selectedQuantity =
                availableStock; // If quantity is more than stock, set to stock limit
          }
        }
        CartItemSql cartItem = CartItemSql(
            id: data.id,
            inventoryId: item['inventory_id'],
            itemId: item['item_id'],
            name: item['item_name'],
            description: "",
            price: item['isEditablePriceWhenSale'] == "N" && data.isEditPrice ==true ? double.parse(item['item_price'].toString()) : item['isEditablePriceWhenSale'] == "Y" && data.isEditPrice ==true?data.price : double.parse(item['item_price'].toString()),
            taxAmount: double.parse(item['tax_amount'].toString()),
            quantity: selectedQuantity,
            stock:double.parse( item['stock_quantity'].toString()),
            itemImage: item['item_image'],
            branchId: item['branch_id'],
            isTrackStock: item['is_track_stock'],
            mrp: double.parse(item['mrp'].toString()),
            cost: double.parse(item['cost_price'].toString()),
            sellingPrice: double.parse(item['selling_price'].toString()),
            itemType: "regular",
            taxesList: item['taxes'] ?? [],
            taxType: item['tax_type'],

            isEditPrice: item['isEditablePriceWhenSale'] == "N" ? false : data.isEditPrice,
            editablePrice: item['isEditablePriceWhenSale'],
            stockDataType: item['stock_unit_data_type'],
            stockUnitId: item['stockunit_id'],
            status: 'active',
          length: data.length,  // This is missing
          width: data.width,    // This is missing


        );
        await updateCartItem(cartItem);
        // validCartItems.add(cartItem);
      }
    });

    await loadCartItems();

    // _cartItems = await CartDatabaseHelper.getCartItems();
    // calculatedBillDetails = await CartDatabaseHelper.calculateCartTotals();
    notifyListeners();
  }
  /// Load hold bills from the database
  Future<void> loadHoldBills() async {
    _holdBills = await CartDatabaseHelper.getHoldBills();
    notifyListeners();
  }

  /// Save a cart item
  Future<void> saveCartItem(CartItemSql cartItem) async {
    await CartDatabaseHelper.saveCartItem(cartItem);
    await loadCartItems();
  }

  /// Update a cart item
  Future<void> updateCartItem(CartItemSql cartItem) async {
    await CartDatabaseHelper.updateCartItem(cartItem);
    await loadCartItems();
  }

  /// Get a cart item by its ID
  Future<CartItemSql?> getCartItemById(int id) async {
    return await CartDatabaseHelper.getCartItemById(id);
  }

  /// Get a cart item by its Item ID
  Future<CartItemSql?> getCartItemByItemId(int itemId) async {
    return await CartDatabaseHelper.getCartItemByItemId(itemId);
  }

  /// Delete a cart item
  Future<void> deleteCartItem(int id) async {
    await CartDatabaseHelper.deleteCartItem(id);
    await loadCartItems();
  }

  /// Clear all cart items
  Future<void> clearCart() async {
    await CartDatabaseHelper.clearCart();
    await loadCartItems();
  }

  /// Hold a bill and associate it with cart items
  Future<void> holdBill(String billName) async {
    int holdBillId = await CartDatabaseHelper.holdBill(billName);
    if (holdBillId > 0) {
      await loadCartItems();
      await loadHoldBills();

    }
  }

  /// Resume a hold bill
  Future<void> resumeHoldBill(int holdBillId) async {
    await CartDatabaseHelper.resumeHoldBill(holdBillId);
    await loadHoldBills();

    await loadCartItems();
  }

  /// Delete a hold bill
  Future<void> deleteHoldBill(int holdBillId) async {
    await CartDatabaseHelper.deleteHoldBill(holdBillId);
    await loadCartItems();
    await loadHoldBills();
  }

  /// Hold a specific cart item
  Future<void> holdCartItem(int id) async {
    await CartDatabaseHelper.holdCartItem(id);
    await loadCartItems();
  }

  /// Get cart items associated with a hold bill
  Future<List<CartItemSql>> getCartItemsByHoldBill(int holdBillId) async {
    return await CartDatabaseHelper.getCartItemsByHoldBill(holdBillId);
  }

  /// Calculate cart totals (subtotal, tax)
  Future<Map<String, double>> calculateCartTotals() async {
    return await CartDatabaseHelper.calculateCartTotals();
  }
}

class CartItemSql {
  final int? id;
  final int? inventoryId;
  final int? itemId;
  final String? name;
  final String? description;

  double? price;
  double? taxAmount;
  final num quantity;
  final num? stock;
  final String? itemImage;
  final int? branchId;
  final String? isTrackStock;
  final double? mrp;
  final double? cost;
  final double? sellingPrice;
  final String itemType;
  final dynamic taxesList;
  final String? editablePrice;
  final bool isEditPrice;
  final String? stockDataType;
  final int? stockUnitId;
  final String status;
  final String? taxType;
  final double? quickSalePrice;
  // Add these new fields for sqft
  final double? length;
  final double? width;

  CartItemSql({
    this.id,
    required this.inventoryId,
    required this.itemId,
    required this.name,
    required this.description,
    required this.price,
    required this.taxAmount,
    required this.quantity,
    required this.stock,
    required this.itemImage,
    required this.branchId,
    required this.isTrackStock,
    required this.mrp,
    required this.cost,
    required this.sellingPrice,
    required this.itemType,
    required this.taxesList,
    this.editablePrice,
    this.isEditPrice = false,
    this.stockDataType,
    this.stockUnitId,
    this.quickSalePrice,
    this.taxType,
    required this.status,
    // Initialize new fields
    this.length,
    this.width,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'inventory_id': inventoryId,
      'item_id': itemId,
      'name': name,
      'description': description,
      'price': price,
      'tax_amount': taxAmount,
      'quantity': quantity,
      'stock': stock,
      'itemImage': itemImage,
      'branch_id': branchId,
      'is_track_stock': isTrackStock,
      'mrp': mrp,
      'cost': cost,
      'selling_price': sellingPrice,
      'item_type': itemType,
      'taxes': jsonEncode(taxesList),
      'editablePrice': editablePrice,
      'isEditPrice': isEditPrice ? 1 : 0,
      'stockDataType': stockDataType,
      'stockUnitId': stockUnitId,
      'status': status,
      "taxType": taxType,
      "quickSalePrice": quickSalePrice,
      // Add new fields to JSON
      "length": length,
      "width": width,
    };
  }

  factory CartItemSql.fromJson(Map<String, dynamic> json) {
    return CartItemSql(
      id: json['id'],
      inventoryId: json['inventory_id'],
      itemId: json['item_id'],
      name: json['name'].toString(),
      description: json['description'],
      price: json['price'],
      taxAmount: json['tax_amount'],
      quantity: json['quantity'],
      stock: json['stock'],
      itemImage: json['itemImage'],
      branchId: json['branch_id'],
      isTrackStock: json['is_track_stock'],
      mrp: json['mrp'],
      cost: json['cost'],
      sellingPrice: json['selling_price'],
      itemType: json['item_type'],
      taxesList: jsonDecode(json['taxes']),
      editablePrice: json['editablePrice'],
      isEditPrice: json['isEditPrice'] == 1,
      stockDataType: json['stockDataType'],
      stockUnitId: json['stockUnitId'],
      quickSalePrice: json['quickSalePrice'],
      taxType: json['taxType'],
      status: json['status'],
      // ✅ FIXED: Proper null-safe parsing
      length: json['length'] != null ? double.tryParse(json['length'].toString()) : null,
      width: json['width'] != null ? double.tryParse(json['width'].toString()) : null,
    );
  }

  CartItemSql copyWith({
    int? id,
    int? inventoryId,
    int? itemId,
    String? name,
    String? description,
    double? price,
    double? taxAmount,
    num? quantity,
    num? stock,
    String? itemImage,
    int? branchId,
    String? isTrackStock,
    double? mrp,
    double? cost,
    double? sellingPrice,
    String? itemType,
    dynamic taxesList,
    String? editablePrice,
    bool? isEditPrice,
    String? stockDataType,
    int? stockUnitId,
    double? quickSalePrice,
    String? taxType,
    String? status,
    // Add new fields to copyWith
    double? length,
    double? width,
  }) {
    return CartItemSql(
      id: id ?? this.id,
      inventoryId: inventoryId ?? this.inventoryId,
      itemId: itemId ?? this.itemId,
      name: name ?? this.name,
      description: description ?? this.description,
      price: price ?? this.price,
      taxAmount: taxAmount ?? this.taxAmount,
      quantity: quantity ?? this.quantity,
      stock: stock ?? this.stock,
      itemImage: itemImage ?? this.itemImage,
      branchId: branchId ?? this.branchId,
      isTrackStock: isTrackStock ?? this.isTrackStock,
      mrp: mrp ?? this.mrp,
      cost: cost ?? this.cost,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      itemType: itemType ?? this.itemType,
      taxesList: taxesList ?? this.taxesList,
      editablePrice: editablePrice ?? this.editablePrice,
      isEditPrice: isEditPrice ?? this.isEditPrice,
      stockDataType: stockDataType ?? this.stockDataType,
      stockUnitId: stockUnitId ?? this.stockUnitId,
      quickSalePrice: quickSalePrice ?? this.quickSalePrice,
      taxType: taxType ?? this.taxType,
      status: status ?? this.status,
      // Copy new fields
      length: length ?? this.length,
      width: width ?? this.width,
    );
  }
}

// class CartItemSql {
//   final int? id;
//   final int? inventoryId;
//   final int? itemId;
//   final String? name;
//   final String? description;
//   double? price;
//   double? taxAmount;
//   final num quantity;
//   final num? stock;
//   final String? itemImage;
//   final int? branchId;
//   final String? isTrackStock;
//   final double? mrp;
//   final double? cost;
//   final double? sellingPrice;
//   final String itemType;
//   final dynamic taxesList;
//   final String? editablePrice;
//   final bool isEditPrice;
//   final String? stockDataType;
//   final int? stockUnitId;
//   final String status;
//   final String? taxType;
//   final double? quickSalePrice;
//   final double? length;
//   final double? width;
//
//   CartItemSql({
//     this.id,
//     required this.inventoryId,
//     required this.itemId,
//     required this.name,
//     required this.description,
//     required this.price,
//     required this.taxAmount,
//     required this.quantity,
//     required this.stock,
//     required this.itemImage,
//     required this.branchId,
//     required this.isTrackStock,
//     required this.mrp,
//     required this.cost,
//     required this.sellingPrice,
//     required this.itemType,
//     required this.taxesList,
//     this.editablePrice,
//     this.isEditPrice = false,
//     this.stockDataType,
//     this.stockUnitId,
//     this.quickSalePrice,
//     this.taxType,
//     required this.status,
//     this.length,
//     this.width,
//   });
//
//
//   /// Convert CartItem to JSON for SQLite storage
//   Map<String, dynamic> toJson() {
//     return {
//       'id': id,
//       'inventory_id': inventoryId,
//       'item_id': itemId,
//       'name': name,
//       'description': description,
//       'price': price,
//       'tax_amount': taxAmount,
//       'quantity': quantity,
//       'stock': stock,
//       'itemImage': itemImage,
//       'branch_id': branchId,
//       'is_track_stock': isTrackStock,
//       'mrp': mrp,
//       'cost': cost,
//       'selling_price': sellingPrice,
//       'item_type': itemType,
//       'taxes': jsonEncode(taxesList),
//       'editablePrice': editablePrice,
//       'isEditPrice': isEditPrice ? 1 : 0,
//       'stockDataType':stockDataType,
//       'stockUnitId':stockUnitId,
//       'status':status,
//       "taxType":taxType,
//       "quickSalePrice":quickSalePrice,
//       "length": length,
//       "width": width,
//     };
//   }
//
//
//   /// Convert JSON from SQLite to CartItem object
//   factory CartItemSql.fromJson(Map<String, dynamic> json) {
//     return CartItemSql(
//         id: json['id'],
//         inventoryId: json['inventory_id'],
//         itemId: json['item_id'],
//         name: json['name'].toString(),
//         description: json['description'],
//         price: json['price'],
//         taxAmount: json['tax_amount'],
//         quantity: json['quantity'],
//         stock: json['stock'],
//         itemImage: json['itemImage'],
//         branchId: json['branch_id'],
//         isTrackStock: json['is_track_stock'],
//         mrp: json['mrp'],
//         cost: json['cost'],
//         sellingPrice: json['selling_price'],
//         itemType: json['item_type'],
//         taxesList: jsonDecode(json['taxes']),
//         editablePrice: json['editablePrice'],
//         isEditPrice: json['isEditPrice'] == 1,
//         stockDataType: json['stockDataType'],
//         stockUnitId: json['stockUnitId'],
//         quickSalePrice: json['quickSalePrice'],
//         taxType: json['taxType'],
//         status: json['status'],
//         length: json['length']?.toDouble(),
//         width: json['width']?.toDouble()
//     );
//   }
//   CartItemSql copyWith({
//     int? id,
//     int? inventoryId,
//     int? itemId,
//     String? name,
//     String? description,
//     double? price,
//     double? taxAmount,
//     num? quantity,
//     num? stock,
//     String? itemImage,
//     int? branchId,
//     String? isTrackStock,
//     double? mrp,
//     double? cost,
//     double? sellingPrice,
//     String? itemType,
//     dynamic taxesList,
//     String? editablePrice,
//     bool? isEditPrice,
//     String? stockDataType,
//     int? stockUnitId,
//     double? quickSalePrice,
//     String? taxType,
//     String? status,
//   }) {
//     return CartItemSql(
//       id: id ?? this.id,
//       inventoryId: inventoryId ?? this.inventoryId,
//       itemId: itemId ?? this.itemId,
//       name: name ?? this.name,
//       description: description ?? this.description,
//       price: price ?? this.price,
//       taxAmount: taxAmount ?? this.taxAmount,
//       quantity: quantity ?? this.quantity,
//       stock: stock ?? this.stock,
//       itemImage: itemImage ?? this.itemImage,
//       branchId: branchId ?? this.branchId,
//       isTrackStock: isTrackStock ?? this.isTrackStock,
//       mrp: mrp ?? this.mrp,
//       cost: cost ?? this.cost,
//       sellingPrice: sellingPrice ?? this.sellingPrice,
//       itemType: itemType ?? this.itemType,
//       taxesList: taxesList ?? this.taxesList,
//       editablePrice: editablePrice ?? this.editablePrice,
//       isEditPrice: isEditPrice ?? this.isEditPrice,
//       stockDataType: stockDataType ?? this.stockDataType,
//       stockUnitId: stockUnitId ?? this.stockUnitId,
//       quickSalePrice:  quickSalePrice ?? this.quickSalePrice,
//       taxType: taxType ?? this.taxType,
//       status: status ?? this.status,
//       length: length ?? this.length,
//       width: width ?? this.width,
//     );
//   }
// }
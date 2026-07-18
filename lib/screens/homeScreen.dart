import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:pos/Services/cartManagerService.dart';
import 'package:pos/config/AppColors.dart';
import 'package:flutter/material.dart';
import 'package:pos/config/apiConfig.dart';
import 'package:pos/screens/CategoryScreen.dart';
import 'package:flutter/foundation.dart';
import 'package:pos/screens/price_master.dart';
import 'package:pos/widgets/buttonsWidget.dart';
import 'package:pos/widgets/textBoxWidget.dart';
import '../DataStruncture/LoginData.dart';
import '../Providers/HomeProvider.dart';
import '../Services/connectivityService.dart';
import '../Services/storageService.dart';
import '../config/Approutes.dart';
import '../main.dart';
import '../widgets/CommonWidget.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:provider/provider.dart';
import 'cardScreen.dart';
import 'customer_screen.dart';
import 'package:hive/hive.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:pos/config/language_provider.dart';

import 'item_Screen.dart';
import 'menuScreen.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  bool isLoading = false;
  late Box settingsBox;
  bool isGridViewEnabled = false;
  bool isFavouriteModeEnabled = false;
  bool isEnableFavouriteButton = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    loadInit();
    loadCartItems();
    _loadSettings();
    _checkConnectivity();
  }

  // Future<void> loadInit() async {
  //   final categorynotifier = Provider.of<CategoryNotifier>(context, listen: false);
  //   HomeNotifier homenotifier = Provider.of<HomeNotifier>(context, listen: false);
  //   final priceMasterNotifier = Provider.of<PriceMasterNotifier>(context, listen: false);
  //   await priceMasterNotifier.loadPriceMaster();
  //   UserModel? userData = await SessionStorageService.getUserInfo();
  //   setState(() {
  //     isLoading = true;
  //   });
  //   await categorynotifier.loadCategories();
  //  final isEnableFavourite = await homenotifier.isFavouriteItems(userData?.branchId);

  //   setState(() {
  //     homenotifier.isFavouriteModeEnabled=  isEnableFavourite;
  //     homenotifier.isFavouriteButtonEnabled=  isEnableFavourite;
  //     isEnableFavouriteButton = isEnableFavourite;
  //   });
  //   setState(() {

  //     homenotifier.selectedCategoryItems={};
  //     if (categorynotifier.categories.length > 0) {
  //       if(isEnableFavourite==false)
  //        homenotifier.selectedCategoryItems = categorynotifier.categories[0];
  //     } else {
  //       homenotifier.selectedCategoryItems = {};
  //     }
  //   });
  //   await homenotifier.fetchSalesItems(null);
  //   setState(() {
  //     isLoading = false;
  //   });
  // }

    Future<void> loadInit() async {
    final categorynotifier = Provider.of<CategoryNotifier>(context, listen: false);
    HomeNotifier homenotifier = Provider.of<HomeNotifier>(context, listen: false);
    final priceMasterNotifier = Provider.of<PriceMasterNotifier>(context, listen: false);
 
    await priceMasterNotifier.loadPriceMaster();
    if (!mounted) return; // ← ADD (1st await பிறகு)
 
    UserModel? userData = await SessionStorageService.getUserInfo();
    if (!mounted) return; // ← ADD (2nd await பிறகு)
 
    setState(() {
      isLoading = true;
    });
 
    await categorynotifier.loadCategories();
    if (!mounted) return; // ← ADD (3rd await பிறகு)
 
    final isEnableFavourite = await homenotifier.isFavouriteItems(userData?.branchId);
    if (!mounted) return; // ← ADD (4th await பிறகு)
 
    setState(() {
      homenotifier.isFavouriteModeEnabled = isEnableFavourite;
      homenotifier.isFavouriteButtonEnabled = isEnableFavourite;
      isEnableFavouriteButton = isEnableFavourite;
    });
 
    setState(() {
      homenotifier.selectedCategoryItems = {};
      if (categorynotifier.categories.length > 0) {
        if (isEnableFavourite == false)
          homenotifier.selectedCategoryItems = categorynotifier.categories[0];
      } else {
        homenotifier.selectedCategoryItems = {};
      }
    });
 
    await homenotifier.fetchSalesItems(null);
    if (!mounted) return; // ← ADD (5th await பிறகு)
 
    setState(() {
      isLoading = false;
    });
  }

  void loadCartItems() {
    MyCartNotifier notifier = Provider.of<MyCartNotifier>(context, listen: false);
    notifier.updateLatestItems();
  }

  final ConnectivityService _connectivityService = ConnectivityService();
  bool isOffline = false;

  Future<void> _checkConnectivity() async {
    final result = await _connectivityService.checkConnectivity();
    if (!mounted) return; // ← ADD
    setState(() {
      isOffline = result == ConnectivityResult.none;
    });
  }

  void _startListening() {
    _connectivityService.startListening(onConnectivityChanged: _onConnectivityChanged);
  }

  void _stopListening() {
    _connectivityService.stopListening();
  }

  Future<void> _onConnectivityChanged(List<ConnectivityResult> result) async {
    if (!mounted) return;
    setState(() {
      isOffline = result.contains(ConnectivityResult.none);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _startListening();
  }

  @override
  void dispose() {
    _stopListening();
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  void _loadSettings() async {
    settingsBox = await Hive.openBox('settingsBox');
    if (!mounted) return; // ← ADD
    setState(() {
      isGridViewEnabled = settingsBox.get('enableGridView', defaultValue: false);
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  @override
  Widget build(BuildContext context) {
    CartNotifier cartnotifier = Provider.of<CartNotifier>(context);
    PriceMasterNotifier priceMasternotifier = Provider.of<PriceMasterNotifier>(context);
    HomeNotifier homenotifier = Provider.of<HomeNotifier>(context);
    CustomerNotifier customernotifier = Provider.of<CustomerNotifier>(context);

    return  WillPopScope(
        onWillPop: () async {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => MenuScreen()),
          );
          return false;
        },
        child:PublicScaffold(
      isCartMenu: true,
      appBar: null,
      body: Column(
        children: [
          Expanded(
            child: _buildHomeScreen(isLoading: isLoading),
          ),
        ],
      ),
      isBottomNavigationBar: true,
      isLoading: isLoading,
      isDrawerBar: true,
      initialBottomIndex: 1,
      isOfflineScreen: true,
    )
    );
  }

  bool isShowFilterProduct = false;

  Widget _buildHomeScreen({isLoading = false}) {
    CartNotifier cartnotifier = Provider.of<CartNotifier>(context);
    PriceMasterNotifier priceMasternotifier = Provider.of<PriceMasterNotifier>(context);
    HomeNotifier homenotifier = Provider.of<HomeNotifier>(context);
    CustomerNotifier customernotifier = Provider.of<CustomerNotifier>(context);
    CategoryNotifier categoryNotifier = Provider.of<CategoryNotifier>(context);

    List<Map<String, dynamic>> filteredProducts = [];
    List<Map<String, dynamic>> filteredCategories = [];
    if (_searchQuery.isNotEmpty) {
      if (RegExp(r'^\d+$').hasMatch(_searchQuery)) {
        filteredProducts = homenotifier.CurrentAllProductItems.where((product) {
          final sku = product['sku']?.toString() ?? '';
          return sku == _searchQuery;
        }).toList();
      } else {
        filteredProducts = homenotifier.CurrentAllProductItems.where((product) {
          final itemName = product['item_name']?.toString().toLowerCase() ?? '';
          final categoryName = product['category_name'].toString().toLowerCase();
          final queryLower = _searchQuery.toLowerCase();
          return itemName.contains(queryLower) || categoryName.contains(queryLower);
        }).toList();
      }
      setState(() {
        isShowFilterProduct = true;
      });
    } else {
      filteredProducts = homenotifier.CurrentProductItems;
      setState(() {
        isShowFilterProduct = false;
      });
    }

    void _startBarcodeScanning() {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BarcodeScannerScreen(),
        ),
      );
    }

    return Column( // Keep the top-level Column
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                // Wholesale Toggle
                if (customernotifier.selectCustomerToSale.isEmpty &&
                    priceMasternotifier.wholeSalePriceKey != null &&  (homenotifier.selectedPriceMaster ==null || homenotifier.selectedPriceMaster!.isEmpty))
                  Padding(
                    padding:  EdgeInsets.symmetric(horizontal: 8.0),
                    child: _buildWholesaleToggle(homenotifier, customernotifier),
                  ),
                // Quick Sale
                Padding(
                  padding:  EdgeInsets.symmetric(horizontal: 8.0),
                  child: _buildTabIcon(
                    icon: Icons.add_shopping_cart,
                    label: 'quick_sale'.tr,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => QuickSaleScreen()),
                      );
                    },
                  ),
                ),
                // Hold Bills
                Padding(
                  padding:  EdgeInsets.symmetric(horizontal: 8.0),
                  child: _buildTabIcon(
                    icon: Icons.save,
                    label: 'hold_bills'.tr,
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => HoldBillScreen()),
                      );
                    },
                  ),
                ),
                // Add Customer
                if (homenotifier.EnabledWholeSale == false)
                  Padding(
                    padding:  EdgeInsets.symmetric(horizontal: 8.0),
                    child: _buildTabIcon(
                      icon: Icons.person_add,
                      label: 'add_customer'.tr,
                      onTap: () async {
                        final newCustomer =
                      await  Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SelectCustomerScreen(
                              isSaleMode: true, // ✅ popup will show
                              onCustomerSelected: (customer,selectedCustomerWithItems) {
    if (selectedCustomerWithItems.isNotEmpty) {
      Navigator.popAndPushNamed(
        context,Approutes.cardScreen
        // MaterialPageRoute(builder: (context) => MyCartScreen()),
        //     (route) => false,
      );
    } else {
                                // if(selectedCutomerWithItems.isNotEmpty){
                                //
                                // }
                                // else {
                                  Navigator.pop(context);

                                }
                                // Handle selected customer
                              },
                            ),
                          ),
                        );
                        // await Navigator.push(
                        //   context,
                        //   MaterialPageRoute(
                        //     builder: (context) => SelectCustomerScreen(
                        //       onCustomerSelected: (selectedCustomer) {
                        //         Navigator.pop(context);
                        //       },
                        //     ),
                        //   ),
                        // );
                      },
                    ),
                  ),
                // Price Setting
                Padding(
                  padding:  EdgeInsets.symmetric(horizontal: 8.0),
                  child: _buildTabIcon(
                    icon: Icons.attach_money,
                    label: 'price_setting'.tr,
                    onTap: () async {
                      final selectedPriceMaster = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => SelectPriceMasterScreen(),
                        ),
                      );
                      if (selectedPriceMaster != null) {
                        setState(() {
                          homenotifier.EnabledWholeSale=false;
                        });
                        homenotifier.selectPriceMaster(selectedPriceMaster);
                        await homenotifier.fetchSalesItems(
                          homenotifier.selectedCategoryItems?['category_id'],
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        SelectedCustomerWidget(onRemoveCustomer: (String value)async{
          if(value == 'Y'){
            MyCartNotifier cartNotifier =
            Provider.of<MyCartNotifier>(context, listen: false);
           await cartNotifier.clearCart();
          }
        },),
        if (homenotifier.selectedPriceMaster != null)
          Padding(
            padding:  EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: 'Selected Price Master : ',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        TextSpan(
                          text: homenotifier.selectedPriceMaster?['price_master_name'] ?? 'na'.tr,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDarkColor,
                          ),
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.clear, color: Colors.red),
                  onPressed: () {

                    homenotifier.selectPriceMaster(null);
                    homenotifier.fetchSalesItems(
                      homenotifier.selectedCategoryItems?['category_id'],
                    );
                  },
                ),
              ],
            ),
          ),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: CustomTextField2(
                      prefixIcon: Icons.search,
                      labelText: 'search_items'.tr,
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                    ),
                  ),


                  CustomButton2(text: 'Scan'.tr, icon: null, onTap: _startBarcodeScanning,buttonColor: AppColors.secondaryDarkColor,textColor: AppColors.primaryDarkColor,),
                  // TextButton(
                  //   onPressed: _startBarcodeScanning,
                  //   child: Icon(
                  //     Icons.qr_code_scanner,
                  //     size: 40,
                  //   ),
                  // ),
                ],
              ),
            ],
          ),
        ),
        CategoryButton(
          isLoading: isLoading,
          filteredCategories: _searchQuery.isNotEmpty ? filteredCategories : null,
        ), // This is a complex stateful widget, refactoring can be done later if needed.
        Expanded(
          child: _searchQuery.isNotEmpty && filteredProducts.isEmpty
              ? Center(child: Text("No items found for '$_searchQuery'"))
              : SalesItemsWidget(
            isShowFilterProduct: isShowFilterProduct,
            products: filteredProducts,
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySearchResults(List<Map<String, dynamic>> categories) {
    // This logic is simplified and moved to the main build method.
    // If no products are found, we show a "No items found" message.
    return Center(child: Text("No categories or items found."));
  }

  // Widget _buildWholesaleToggle(HomeNotifier homenotifier, CustomerNotifier customernotifier) {
  //   return Column(
  //     mainAxisSize: MainAxisSize.min,
  //     children: [
  //       Container(
  //         height: 32,
  //         width: 60,
  //         decoration: BoxDecoration(
  //           borderRadius: BorderRadius.circular(16),
  //           color: homenotifier.EnabledWholeSale ? AppColors.successColor.withOpacity(0.2) : Colors.grey[200],
  //         ),
  //         child: Switch(
  //           value: homenotifier.EnabledWholeSale,
  //           onChanged: (value) async {
  //             setState(() {
  //               homenotifier.EnabledWholeSale = value;
  //             });
  //             await customernotifier.selectCustomer(null);
  //             // Reset Price Master when Wholesale is toggled
  //             homenotifier.selectPriceMaster(null);
  //             await homenotifier.loadInventoryListBasedOnCategory(homenotifier.selectedCategoryItems?['category_id']);
  //           },
  //           activeColor: AppColors.successColor,
  //           activeTrackColor: AppColors.successColor.withOpacity(0.4),
  //           inactiveThumbColor: Colors.grey[600],
  //           inactiveTrackColor: Colors.grey[400],
  //         ),
  //       ),
  //       SizedBox(height: 4),
  //       Text(
  //         'wholesale'.tr,
  //         style: TextStyle(
  //           color: AppColors.primaryDarkColor,
  //           fontSize: 12,
  //           fontWeight: FontWeight.w500,
  //         ),
  //       ),
  //     ],
  //   );
  // }
  Widget _buildWholesaleToggle(HomeNotifier homenotifier, CustomerNotifier customernotifier) {
    return Builder(
      builder: (context) {
        final screenWidth = MediaQuery.of(context).size.width;
        final isTablet = screenWidth > 600;

        final toggleSize = isTablet ? 47.0 : 32.0;
        final iconSize = isTablet ? 47.0 : 32.0;
        final fontSize = isTablet ? 16.0 : 12.0;
        final spacing = isTablet ? 8.0 : 4.0;
        final borderRadius = isTablet ? 28.0 : 16.0;
        final isEnabled = homenotifier.EnabledWholeSale;


        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onTap: () async {
                setState(() {
                  homenotifier.EnabledWholeSale = !isEnabled;
                });
                await customernotifier.selectCustomer(null);
                homenotifier.selectPriceMaster(null);
                await homenotifier.fetchSalesItems(
                  homenotifier.selectedCategoryItems?['category_id'],
                );
              },
              child: Container(
                height: toggleSize,
                width: toggleSize * 2,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(borderRadius),
                  color: isEnabled
                      ? AppColors.successColor.withOpacity(0.2)
                      : Colors.grey[300],
                ),
                alignment:isEnabled ? Alignment.centerRight:Alignment.center,
                child: Icon(
                  isEnabled ? Icons.check_circle : Icons.circle,
                  color: isEnabled ? AppColors.successColor : Colors.grey[600],
                  size: iconSize,
                ),
              ),
            ),
            SizedBox(height: spacing),
            Text(
              'wholesale'.tr,
              style: TextStyle(
                color: AppColors.primaryDarkColor,
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTabIcon({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    double labelFontSize = 12;
    double iconSize = 32;
    if (MediaQuery.of(context).size.width >= 600) {
      labelFontSize = 16;
      iconSize = 47;
    }

    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 600;
    final spacing = isTablet ? 8.0 : 4.0;
    return Tooltip(
      message: label,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: iconSize,
              color: AppColors.primaryDarkColor,
            ),
            SizedBox(height: spacing),
            Text(
              label,
              style: TextStyle(
                color: AppColors.primaryDarkColor,
                fontSize: labelFontSize,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class SelectPriceMasterScreen extends StatefulWidget {
   SelectPriceMasterScreen({Key? key}) : super(key: key);

  @override
  _SelectPriceMasterScreenState createState() => _SelectPriceMasterScreenState();
}

class _SelectPriceMasterScreenState extends State<SelectPriceMasterScreen> {
  bool isLoading = false;

  @override
  void initState() {
    super.initState();
    loadPriceMasters();
  }

  Future<void> loadPriceMasters() async {
    setState(() {
      isLoading = true;
    });
    final priceMasterNotifier = Provider.of<PriceMasterNotifier>(context, listen: false);
    await priceMasterNotifier.loadPriceMaster();
    if (!mounted) return; // ← ADD
    setState(() {
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final priceMasterNotifier = Provider.of<PriceMasterNotifier>(context);

    // Filter out price masters with the name 'wholesale'.tr
    final filteredPriceMasters = priceMasterNotifier.priceMasterList
        .asMap()
        .entries
        .where((entry) => entry.value['price_master_name']?.toString().toLowerCase() != 'wholesale')
        .toList();

    return PublicScaffold(
      isOfflineScreen: true,
      isLoading: isLoading,
      title: 'select_price_master'.tr,
      body: ListView.builder(
        itemCount: filteredPriceMasters.length,
        itemBuilder: (context, index) {
          final item = filteredPriceMasters[index].value;
          final originalIndex = filteredPriceMasters[index].key; // Keep track of original index if needed
          return PriceMasterSelectionCard(
            item: item,
            onSelect: () {
              Navigator.pop(context, item); // Return selected Price Master
            },
          );
        },
      ),
    );
  }
}

class PriceMasterSelectionCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onSelect;

   PriceMasterSelectionCard({
    Key? key,
    required this.item,
    required this.onSelect,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3, // Subtle shadow for depth
      margin:  EdgeInsets.symmetric(horizontal: 10, vertical: 5), // Balanced margin
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15), // Modern rounded corners
      ),
      color: Colors.white, // Clean white background
      child: InkWell(
        onTap: onSelect,
        borderRadius: BorderRadius.circular(15), // Match card's border radius
        splashColor: Colors.blueAccent.withOpacity(0.2), // Professional splash effect
        highlightColor: Colors.blueAccent.withOpacity(0.1), // Subtle highlight effect
        child: Padding(
          padding:  EdgeInsets.all(12), // Consistent padding
          child: Row(
            children: [
              // Leading Icon
              Container(
                padding:  EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blueAccent.withOpacity(0.1), // Light background for icon
                  shape: BoxShape.circle,
                ),
                child:  Icon(
                  Icons.account_balance_wallet, // Professional icon for price master
                  size: 28,
                  color: Colors.blueAccent,
                ),
              ),
               SizedBox(width: 12), // Space between icon and text
              // Main Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['price_master_name'] ?? 'price_master_name'.tr,
                      style:  TextStyle(
                        fontSize: 16, // Larger font for better readability
                        fontWeight: FontWeight.w600, // Professional weight
                        color: Colors.black87, // High contrast
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                     SizedBox(height: 4), // Space between title and subtitle

                  ],
                ),
              ),
              // Trailing Icon
              Icon(
                Icons.arrow_forward_ios, // Professional trailing icon
                size: 20,
                color: Colors.grey[400], // Subtle color
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryButton extends StatefulWidget {
  bool? isLoading;
  final List<Map<String, dynamic>>? filteredCategories;
  CategoryButton({Key? key, this.isLoading = false, this.filteredCategories})
      : super(key: key);

  @override
  _CategoryButtonState createState() => _CategoryButtonState();
}

//add this
class _CategoryButtonState extends State<CategoryButton> {
  @override
  void initState() {
    super.initState();
    // TODO: implement initState
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadSubCategoriesForCategory();
    });
  }
  int _activeIndex = 0;
//add this
  Future<void> _loadSubCategoriesForCategory() async {
    final itemNotifier = Provider.of<ItemNotifier>(context, listen: false);
    HomeNotifier homenotifier = Provider.of<HomeNotifier>(context, listen: false);
    await itemNotifier.loadSubcategoriesForSales( homenotifier.selectedCategoryItems?['category_id']);

  }
  //end this
  @override
  Widget build(BuildContext context) {
    CategoryNotifier notifier = Provider.of<CategoryNotifier>(context);
    HomeNotifier homenotifier = Provider.of<HomeNotifier>(context);
    ItemNotifier itemNotifier = Provider.of<ItemNotifier>(context);
    final categoriesToShow = widget.filteredCategories ?? notifier.categories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ===== MAIN CATEGORY ROW =====
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // padding: EdgeInsets.all(8),
          child: Row(
            children: [
              if (homenotifier.isFavouriteButtonEnabled == true)
                GestureDetector(
                  onTap: () async {
                    setState(() {
                      homenotifier.isFavouriteModeEnabled =
                      !homenotifier.isFavouriteModeEnabled;
                      _activeIndex = -1;
                      homenotifier.selectedCategoryItems = null;
                      if (homenotifier.isFavouriteModeEnabled) {
                        widget.isLoading = true;
                      }
                      // homenotifier.selectedCategoryItems = null;
                      homenotifier.selectedSubCategory = null;
                    });
                    await homenotifier.fetchSalesItems(null);
                    setState(() {
                      widget.isLoading = false;
                    });
                  },
                  child: Container(
                    // margin: EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: homenotifier.isFavouriteModeEnabled
                          ? AppColors.primaryDarkColor
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black, width: 0.4),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Icon(
                            homenotifier.isFavouriteModeEnabled
                                ? Icons.favorite
                                : Icons.favorite_border,
                            color: homenotifier.isFavouriteModeEnabled
                                ? AppColors.secondaryDarkColor
                                : Colors.black,
                            size: 20,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'favourites'.tr,
                            style: TextStyle(
                              color: homenotifier.isFavouriteModeEnabled
                                  ? AppColors.secondaryDarkColor
                                  : Colors.black,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ...List.generate(categoriesToShow.length, (index) {
                return GestureDetector(
                  onTap: () async {
                    setState(() {
                      widget.isLoading = true;
                      _activeIndex = index;
                      homenotifier.selectedCategoryItems =
                      categoriesToShow[index];
                      homenotifier.isFavouriteModeEnabled = false;
                      homenotifier.selectedSubCategory={};
                    });

                    // 🔹 Fetch items + subcategories
                    await homenotifier
                        .fetchSalesItems(categoriesToShow[index]["category_id"]);
                    await _loadSubCategoriesForCategory();

                    setState(() {
                      widget.isLoading = false;
                    });
                  },
                  child: categoryButton(
                    categoriesToShow[index]["category_name"]!,
                    Colors.white,
                    null,
                    ApiConfig.ApiBaseURL +
                        (categoriesToShow[index]["category_image"] ?? ''),
                    isActive: _activeIndex == index &&
                        widget.filteredCategories == null &&
                        !homenotifier.isFavouriteModeEnabled,
                  ),
                );
              }),
            ],
          ),
        ),

        // ===== SUBCATEGORY ROW =====
        if (itemNotifier.salesSubCategories.value.isNotEmpty) ...[
          // SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: List.generate(itemNotifier.salesSubCategories.value.length, (index) {
                final sub = itemNotifier.salesSubCategories.value[index];
                return GestureDetector(
                  onTap: () async {
                    setState(() {
                      widget.isLoading = true;
                      // Check if the tapped subcategory is already selected
                      if (homenotifier.selectedSubCategory?['category_id'] == sub['category_id']) {
                        // If yes, deselect it
                        homenotifier.selectedSubCategory = {};
                      } else {
                        // If no, select it
                        homenotifier.selectedSubCategory = sub;
                      }
                    });

                    await homenotifier.fetchSalesItems(null);

                    setState(() {
                      widget.isLoading = false;
                    });
                  },
                  child: subCategoryButton(
                    sub["category_name"] ?? "Unnamed",
                    Colors.black,
                    isActive: homenotifier.selectedSubCategory?['category_id'] == sub['category_id'],
                  ),
                );
              }),
            ),
          ),
        ],
      ],
    );
  }

  Widget categoryButton(
      String label, Color color, Color? textColor, String imageUrl,
      {bool isActive = false}) {
    return Container(
      margin: EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isActive ? AppColors.primaryDarkColor : color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black, width: 0.4),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: Image.network(
              imageUrl,
              height: 30,
              width: 30,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return CircleAvatar(
                  radius: 15,
                  backgroundColor: Colors.grey[300],
                  child: Icon(Icons.image, color: Colors.white),
                );
              },
            ),
          ),
          Container(
            padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            child: Text(
              label,
              style: TextStyle(
                color: isActive
                    ? AppColors.secondaryDarkColor
                    : (textColor ?? Colors.black),
                fontSize: isActive ? 18 : 16,
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget subCategoryButton(
      String label, Color color,
      {bool isActive = false, Color? textColor, String? imageUrl}) {
    return Container(
      // margin: EdgeInsets.fromLTRB(5, 5, 5, 10), // Added bottom margin
      padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: isActive ? AppColors.primaryDarkColor : Colors.white,
        borderRadius: BorderRadius.circular(20), // Pill shape
        border: Border.all(
          color: isActive ? AppColors.primaryDarkColor : Colors.grey[300]!,
          width: 1.5,
        ),
        boxShadow: [
          if (isActive)
            BoxShadow(
              color: AppColors.primaryDarkColor.withOpacity(0.3),
              blurRadius: 5,
              offset: Offset(0, 2),
            ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isActive ? Icons.check_circle : Icons.label_outline,
            size: 18,
            color: isActive ? Colors.white : Colors.grey[600],
          ),
          SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.white : (textColor ?? Colors.black87),
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
class SalesItemsWidget extends StatelessWidget {
  final bool isShowFilterProduct;
  final List<Map<String, dynamic>> products;
  static final ValueNotifier<bool> _isGridViewEnabled = ValueNotifier<bool>(false);

  SalesItemsWidget({
    Key? key,
    required this.isShowFilterProduct,
    required this.products,
  }) : super(key: key) {
    // Load the setting once
    Hive.openBox('settingsBox').then((box) {
      _isGridViewEnabled.value = box.get('enableGridView', defaultValue: false);
    });
  }

  @override
  Widget build(BuildContext context) {

    return ValueListenableBuilder<bool>(
      valueListenable: _isGridViewEnabled,
      builder: (context, isGridViewEnabled, child) {
        return SalesScreenContainer(
          isGridViewEnabled: isGridViewEnabled,
          products: products,
          isShowFilterProduct: isShowFilterProduct,
        );
      },
    );
  }
}




class SalesScreenContainer extends StatelessWidget {
  final bool isGridViewEnabled;
  final bool isShowFilterProduct;
  final List<Map<String, dynamic>> products;

  SalesScreenContainer({
    required this.isGridViewEnabled,
    required this.products,
    required this.isShowFilterProduct,
  });

  @override
 @override
Widget build(BuildContext context) {
  double screenWidth = MediaQuery.of(context).size.width;
  int crossAxisCount = (screenWidth / 190).floor().clamp(2, 10);
  double childAspectRatio = screenWidth > 600 ? 0.8 : 0.75;

  // Sort by price ascending
  final sortedProducts = [...products]
    ..sort((a, b) {
      final priceA = double.tryParse(a['item_price']?.toString() ?? '0') ?? 0;
      final priceB = double.tryParse(b['item_price']?.toString() ?? '0') ?? 0;
      return priceA.compareTo(priceB);
    });

  return isGridViewEnabled
      ? GridView.builder(
          key:  PageStorageKey<String>('productGridView'),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 2,
            mainAxisSpacing: 2,
            childAspectRatio: childAspectRatio,
          ),
          itemCount: sortedProducts.length,
          itemBuilder: (context, index) {
            Map<String, dynamic> item = sortedProducts[index];
            return ProductCard(
              isShowFilterProduct: isShowFilterProduct,
              isGridViewEnabled: isGridViewEnabled,
              item: item,
            );
          },
        )
      : Material(
          color: Colors.transparent,
          child: ListView.builder(
            key:  PageStorageKey<String>('productListView'),
            itemCount: sortedProducts.length,
            itemExtent: 120,
            itemBuilder: (context, index) {
              Map<String, dynamic> item = sortedProducts[index];
              return ProductCard(
                isShowFilterProduct: isShowFilterProduct,
                isGridViewEnabled: isGridViewEnabled,
                item: item,
              );
            },
          ),
        );
}
}
// Unified Barcode Handling Logic from Legacy Code with Support for All Scanner Types



class BarcodeScannerScreen extends StatefulWidget {
  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  String scannerType = 'camera';
  final TextEditingController _bluetoothController = TextEditingController();
  final FocusNode _bluetoothFocusNode = FocusNode();

  final AudioPlayer _audioPlayer = AudioPlayer();
  bool isScanned = false;
  bool hasShownMessage = false;
  bool showNextButton = false;
  RawDatagramSocket? udpSocket;
  CartItemSql? cartItemDetail;
  bool isAddedToCart = false;

  @override
  void initState() {
    super.initState();
    final box = Hive.box('settingsBox');
    scannerType = box.get('scanner_type', defaultValue: 'camera');
    if (scannerType == 'wifi') _startWifiListener();

    if (scannerType == 'bluetooth') {
      // Delay to ensure UI is built before focusing
      Future.delayed(Duration(milliseconds: 300), () {
        _bluetoothFocusNode.requestFocus();
      });
    }
    final HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
    homeNotifier.goToBarcodeScreen=true;
  }

  // @override
  // void dispose() {
  //   udpSocket?.close();
  //   super.dispose();
  // }
  @override
  void dispose() {
    udpSocket?.close();
    _bluetoothFocusNode.dispose();
    super.dispose();
  }

  Future<void> _startWifiListener() async {
    udpSocket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 4210);
    udpSocket!.listen((event) {
      final datagram = udpSocket!.receive();
      if (datagram != null) {
        final barcode = String.fromCharCodes(datagram.data).trim();
        _handleBarcode(barcode);
      }
    });
  }

  Future<void> _handleBarcode(String value) async {
    if (isScanned) return;
    isScanned = true;
    final homeProvider = Provider.of<HomeNotifier>(context, listen: false);

    if (value.isEmpty) { isScanned = false; return; }

    debugPrint('Barcode found! Data: $value');

    final foundItem = homeProvider.CurrentAllProductItems.cast<Map<String,dynamic>>().firstWhere(
          (item) => item['barcode'] == value,
      orElse: () => {},
    );

    if (foundItem.isNotEmpty) {
      final cartNotifier = Provider.of<MyCartNotifier>(context, listen: false);
      final data = await cartNotifier.getCartItemByItemId(foundItem['item_id']);
      setState(() {
        cartItemDetail = data;
        isAddedToCart = data != null;
      });

      try {
        final SavingItem = CartItemSql(
          id: cartItemDetail?.id,
          inventoryId: foundItem['inventory_id'],
          itemId: foundItem['item_id'],
          name: foundItem['item_name'],
          description: "",
          price: double.parse(foundItem['item_price'].toString()),
          taxAmount: double.parse(foundItem['tax_amount'].toString()),
          quantity: (cartItemDetail?.quantity ?? 0) + 1,
          stock: double.parse(foundItem['stock_quantity'].toString()),
          itemImage: foundItem['item_image'],
          branchId: foundItem['branch_id'],
          isTrackStock: foundItem['is_track_stock'],
          mrp: double.parse(foundItem['mrp'].toString()),
          cost: double.parse(foundItem['cost_price'].toString()),
          sellingPrice: double.parse(foundItem['selling_price'].toString()),
          itemType: "regular",
          taxesList: foundItem['taxes'] ?? [],
          isEditPrice: false,
          editablePrice: foundItem['isEditablePriceWhenSale'],
          stockDataType: foundItem['stock_unit_data_type'],
          stockUnitId: foundItem['stockunit_id'],
          status: 'active',
        );

        if (!isAddedToCart) {
          await cartNotifier.saveCartItem(SavingItem);
        } else {
          await cartNotifier.updateCartItem(SavingItem);
        }

        await _audioPlayer.play(AssetSource('scan_success.mp3'));

        setState(() => showNextButton = true);

      } catch (e, stackTrace) {
        if (!hasShownMessage) {
          hasShownMessage = true;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("Error: $e"),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 3),
            ),
          );
        }
        if (kDebugMode) {
          print('Error: $e\n$stackTrace');
        }
      }
    } else {
      if (!hasShownMessage) {
        hasShownMessage = true;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('no_matching_product'.tr),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }

    Future.delayed(Duration(milliseconds: 500), () {
      setState(() {
        isScanned = false;
        hasShownMessage = false;
      });
    });
  }

  Widget _buildScannerByType() {
    switch (scannerType) {
      case 'camera':
        return MobileScanner(
          onDetect: (capture) {
            final barcodeCapture = capture.barcodes.firstOrNull;
            if (barcodeCapture != null && barcodeCapture.rawValue != null) {
              if (barcodeCapture.format == BarcodeFormat.qrCode) {
                if (!hasShownMessage) {
                  hasShownMessage = true;
                  ScaffoldMessenger.of(context).showSnackBar(
                     SnackBar(
                      content: Text('barcodes_only'.tr),
                      backgroundColor: Colors.orange,
                    ),
                  );
                }
                Future.delayed(Duration(seconds: 2), () {
                  setState(() {
                    isScanned = false;
                    hasShownMessage = false;
                  });
                });
                return;
              }
              _handleBarcode(barcodeCapture.rawValue!);
            }
          },
        );
      case 'bluetooth':
        return Container(
          // padding:  EdgeInsets.all(7.0),
          child: TextField(
            controller: _bluetoothController,
            focusNode: _bluetoothFocusNode, // <-- Add this
            autofocus: true,
            onSubmitted: (value) {
              _bluetoothController.clear();
              _handleBarcode(value);
              _bluetoothFocusNode.requestFocus(); // <-- Keep focus after submission
              // _handleBarcode(value);
            },

            decoration: InputDecoration(
              labelText: 'scan_using_bluetooth'.tr,
              border: OutlineInputBorder(),
            ),
          ),
        );
      case 'wifi':
        return Center(child: Text('wifi_scanner_listening'.tr));
      default:
        return Center(child: Text('invalid_scanner'.tr));
    }
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
        onWillPop: () async {
          final HomeNotifier homeNotifier = Provider.of<HomeNotifier>(navigatorKey.currentContext!, listen: false);
          // homeNotifier.goToBarcodeScreen=true;
      setState(() {
        homeNotifier.goToBarcodeScreen
        = false; // ✅ Reset barcode flag
      });
      return true; // ✅ Allow pop
    },
    child: PublicScaffold(

      isOfflineScreen: true,
    title: 'scan_barcode'.tr,
      body: Column(
        children: [
                GoToCartButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => MyCartScreen()),
              );
            },
          ),
        if  (scannerType == 'camera')
          Expanded(flex: 1, child: _buildScannerByType())
        else
          Padding(
            padding:  EdgeInsets.all(8.0),
            child: _buildScannerByType(),
          ),
          if ( scannerType != 'camera')
             Expanded(flex: 9, child: CartScreen()),
          if (showNextButton &&  scannerType == 'camera')
            ElevatedButton(
              onPressed: () {
                setState(() {
                  showNextButton = false;
                  isScanned = false;
                  hasShownMessage = false;
                });
              },
              child:  Text('scan_next'.tr),
            ),
        ],
      ),
    ));
  }
}
/// UPI App information
class UpiAppInfo {
  final String name;
  final String packageName;
  final List<String> smsKeywords;
  
  const UpiAppInfo({
    required this.name,
    required this.packageName,
    required this.smsKeywords,
  });
}

/// Complete list of UPI apps supported by AlertPay
/// Single source of truth for all UPI app package names
class UpiApps {
  // Payment Apps
  static const String phonepe = 'com.phonepe.app';
  static const String googlepay = 'com.google.android.apps.nbu.paisa.user';
  static const String paytm = 'net.one97.paytm';
  static const String amazonpay = 'in.amazon.mShop.android.shopping';
  static const String bhim = 'in.org.npci.upiapp';
  static const String whatsapp = 'com.whatsapp';
  static const String cred = 'com.dreamplug.androidapp';
  static const String freecharge = 'com.freecharge.android';
  static const String mobikwik = 'com.mobikwik_new';
  static const String navi = 'com.naviapp';
  static const String slice = 'com.sliceit.virtue';
  static const String jupiter = 'com.jupiter.money';
  static const String fi = 'com.fi.money';
  static const String fampay = 'com.fampay.app';
  
  // Bank Apps - ICICI
  static const String iciciImobile = 'com.csam.icici.bank.imobile';
  
  // Bank Apps - HDFC
  static const String hdfcPayzapp = 'com.hdfcbank.payzapp';
  static const String hdfcOldPayzapp = 'com.snapwork.hdfc';
  
  // Bank Apps - SBI
  static const String sbiYono = 'com.sbi.lotusintouch';
  static const String sbiAnywhere = 'com.sbi.SBIFreedomPlus';
  
  // Bank Apps - Axis
  static const String axisMobile = 'com.axis.mobile';
  
  // Bank Apps - Kotak
  static const String kotak811 = 'com.msf.kbank.mobile';
  
  // Bank Apps - IDFC
  static const String idfcFirst = 'com.idfcfirstbank.optimus';
  
  // Bank Apps - IndusInd
  static const String indusind = 'com.indusind.mobile';
  
  // Bank Apps - Yes Bank
  static const String yesbank = 'com.enstage.wibmo.hdfc';
  
  // Bank Apps - RBL
  static const String rblMycard = 'com.rblbank.mobank';
  
  // Bank Apps - Bank of Baroda
  static const String bob = 'com.barodampay.app';
  static const String bobWorld = 'com.baroda.bobworld';
  
  // Bank Apps - PNB
  static const String pnbOne = 'com.fss.pnbone';
  
  // Bank Apps - Canara
  static const String canaraBank = 'com.infrasoft.uboi';
  
  // Bank Apps - Union Bank
  static const String unionBank = 'com.fss.ubimobile';
  
  // Bank Apps - Central Bank
  static const String centralBank = 'com.fss.centralbank';
  
  // Bank Apps - Indian Bank
  static const String indianBank = 'com.fss.indianbank';
  
  // Telecom Payment Apps
  static const String airtelPayments = 'com.myairtelapp';
  static const String jioPayments = 'com.jio.myjio';
  
  // Other Payment Apps
  static const String olaMoney = 'com.olacabs.customer';
  static const String flipkartPay = 'com.flipkart.android';
  
  /// Map of package names to display names
  static const Map<String, String> appNames = {
    // Payment Apps
    phonepe: 'PhonePe',
    googlepay: 'Google Pay',
    paytm: 'Paytm',
    amazonpay: 'Amazon Pay',
    bhim: 'BHIM',
    whatsapp: 'WhatsApp Pay',
    cred: 'CRED',
    freecharge: 'Freecharge',
    mobikwik: 'MobiKwik',
    
    // Bank Apps
    iciciImobile: 'ICICI iMobile',
    hdfcPayzapp: 'HDFC PayZapp',
    sbiYono: 'SBI YONO',
    sbiAnywhere: 'SBI Anywhere',
    axisMobile: 'Axis Mobile',
    kotak811: 'Kotak 811',
    idfcFirst: 'IDFC First',
    indusind: 'IndusInd',
    yesbank: 'Yes Bank',
    rblMycard: 'RBL MyCard',
    bob: 'Bank of Baroda',
    bobWorld: 'BOB World',
    pnbOne: 'PNB ONE',
    canaraBank: 'Canara Bank',
    unionBank: 'Union Bank',
    centralBank: 'Central Bank',
    indianBank: 'Indian Bank',
    
    // Telecom
    airtelPayments: 'Airtel Payments',
    jioPayments: 'Jio Payments',
    
    // Others
    olaMoney: 'Ola Money',
    flipkartPay: 'Flipkart Pay',
    navi: 'Navi',
    slice: 'Slice',
    jupiter: 'Jupiter',
    fi: 'Fi',
    fampay: 'FamPay',
  };
  
  /// List of all supported package names
  static const List<String> allPackages = [
    // Payment Apps
    phonepe,
    googlepay,
    paytm,
    amazonpay,
    bhim,
    whatsapp,
    cred,
    freecharge,
    mobikwik,
    
    // Bank Apps
    iciciImobile,
    hdfcPayzapp,
    sbiYono,
    sbiAnywhere,
    axisMobile,
    kotak811,
    idfcFirst,
    indusind,
    yesbank,
    rblMycard,
    bob,
    bobWorld,
    pnbOne,
    canaraBank,
    unionBank,
    centralBank,
    indianBank,
    
    // Telecom
    airtelPayments,
    jioPayments,
    
    // Others
    olaMoney,
    flipkartPay,
    navi,
    slice,
    jupiter,
    fi,
    fampay,
  ];
  
  /// Get app name from package name
  static String getAppName(String packageName) {
    return appNames[packageName] ?? 'UPI App';
  }
  
  /// Check if package is a supported UPI app
  static bool isSupported(String packageName) {
    return allPackages.contains(packageName);
  }
  
  /// Get total count of supported apps
  static int get totalApps => allPackages.length;
  
  /// List of all UPI apps with SMS keywords
  static final List<UpiAppInfo> allApps = [
    // Payment Apps
    UpiAppInfo(name: 'PhonePe', packageName: phonepe, smsKeywords: ['PHONEPE', 'PhonePe']),
    UpiAppInfo(name: 'Google Pay', packageName: googlepay, smsKeywords: ['GOOGLEPAY', 'GPay', 'Google Pay']),
    UpiAppInfo(name: 'Paytm', packageName: paytm, smsKeywords: ['PAYTM', 'Paytm Payments']),
    UpiAppInfo(name: 'Amazon Pay', packageName: amazonpay, smsKeywords: ['AMAZON', 'Amazon Pay']),
    UpiAppInfo(name: 'BHIM', packageName: bhim, smsKeywords: ['BHIM', 'NPCI']),
    UpiAppInfo(name: 'WhatsApp Pay', packageName: whatsapp, smsKeywords: ['WHATSAPP', 'WhatsApp']),
    UpiAppInfo(name: 'CRED', packageName: cred, smsKeywords: ['CRED']),
    UpiAppInfo(name: 'Freecharge', packageName: freecharge, smsKeywords: ['FREECHARGE', 'Freecharge']),
    UpiAppInfo(name: 'MobiKwik', packageName: mobikwik, smsKeywords: ['MOBIKWIK', 'MobiKwik']),
    
    // Bank Apps
    UpiAppInfo(name: 'ICICI iMobile', packageName: iciciImobile, smsKeywords: ['ICICI', 'iMobile']),
    UpiAppInfo(name: 'HDFC PayZapp', packageName: hdfcPayzapp, smsKeywords: ['HDFC', 'PayZapp']),
    UpiAppInfo(name: 'SBI YONO', packageName: sbiYono, smsKeywords: ['SBI', 'YONO', 'SBIUPI']),
    UpiAppInfo(name: 'SBI Anywhere', packageName: sbiAnywhere, smsKeywords: ['SBI', 'SBIUPI']),
    UpiAppInfo(name: 'Axis Mobile', packageName: axisMobile, smsKeywords: ['AXIS', 'AXISBANK']),
    UpiAppInfo(name: 'Kotak 811', packageName: kotak811, smsKeywords: ['KOTAK', 'Kotak Bank']),
    UpiAppInfo(name: 'IDFC First', packageName: idfcFirst, smsKeywords: ['IDFC', 'IDFCFIRST']),
    UpiAppInfo(name: 'IndusInd', packageName: indusind, smsKeywords: ['INDUSIND', 'IndusInd Bank']),
    UpiAppInfo(name: 'Yes Bank', packageName: yesbank, smsKeywords: ['YESBANK', 'Yes Bank']),
    UpiAppInfo(name: 'RBL MyCard', packageName: rblMycard, smsKeywords: ['RBL', 'RBLBANK']),
    UpiAppInfo(name: 'Bank of Baroda', packageName: bob, smsKeywords: ['BARODA', 'BOB']),
    UpiAppInfo(name: 'BOB World', packageName: bobWorld, smsKeywords: ['BARODA', 'BOB']),
    UpiAppInfo(name: 'PNB ONE', packageName: pnbOne, smsKeywords: ['PNB', 'PNBUPI']),
    UpiAppInfo(name: 'Canara Bank', packageName: canaraBank, smsKeywords: ['CANARA', 'CANARABANK']),
    UpiAppInfo(name: 'Union Bank', packageName: unionBank, smsKeywords: ['UNION', 'UNIONBANK']),
    UpiAppInfo(name: 'Central Bank', packageName: centralBank, smsKeywords: ['CENTRAL', 'CENTRALBANK']),
    UpiAppInfo(name: 'Indian Bank', packageName: indianBank, smsKeywords: ['INDIAN', 'INDIANBANK']),
    
    // Telecom
    UpiAppInfo(name: 'Airtel Payments', packageName: airtelPayments, smsKeywords: ['AIRTEL', 'Airtel Money']),
    UpiAppInfo(name: 'Jio Payments', packageName: jioPayments, smsKeywords: ['JIO', 'JioMoney']),
    
    // Others
    UpiAppInfo(name: 'Ola Money', packageName: olaMoney, smsKeywords: ['OLA', 'Ola Money']),
    UpiAppInfo(name: 'Flipkart Pay', packageName: flipkartPay, smsKeywords: ['FLIPKART', 'Flipkart']),
    UpiAppInfo(name: 'Navi', packageName: navi, smsKeywords: ['NAVI']),
    UpiAppInfo(name: 'Slice', packageName: slice, smsKeywords: ['SLICE']),
    UpiAppInfo(name: 'Jupiter', packageName: jupiter, smsKeywords: ['JUPITER']),
    UpiAppInfo(name: 'Fi', packageName: fi, smsKeywords: ['FI']),
    UpiAppInfo(name: 'FamPay', packageName: fampay, smsKeywords: ['FAMPAY']),
  ];
}

// ============================================
// Apple.NET - App Constants
// All province/district data copied exactly from
// the original apple-net constants.ts
// ============================================

// ----------- App Version -----------
const String APP_VERSION = '2.1.0';

// ----------- Admin Contact -----------
const String ADMIN_WHATSAPP = '967774146432';

// ============================================
// Province & District Data
// ============================================

class Province {
  final String id;
  final String name;
  final bool isCapital;
  final List<String> districts;

  const Province({
    required this.id,
    required this.name,
    this.isCapital = false,
    required this.districts,
  });
}

const List<Province> PROVINCES = [
  Province(
    id: 'aden',
    name: 'العاصمة المؤقتة عدن',
    isCapital: true,
    districts: [
      'صيرة (كريتر)',
      'المعلا',
      'التواهي',
      'خور مكسر',
      'المنصورة',
      'الشيخ عثمان',
      'دار سعد',
      'البريقة',
    ],
  ),
  Province(
    id: 'lahj',
    name: 'لحج',
    districts: [
      'الحوطة',
      'تبن',
      'المقاطرة',
      'القبيطة',
      'طور الباحة',
      'المضاربة ورأس العارة',
      'المفلحي',
      'يهر',
      'لبعوس',
      'الحد',
      'الملاح',
      'المسيمير',
      'حبيل جبر',
      'ردفان (الحبيلين)',
    ],
  ),
  Province(
    id: 'abyan',
    name: 'أبين',
    districts: [
      'زنجبار',
      'خنفر (جعار)',
      'لودر',
      'مودية',
      'الوضيع',
      'أحور',
      'المحفد',
      'جيشان',
      'سباح',
      'رصد',
      'سرار',
    ],
  ),
  Province(
    id: 'aldhale',
    name: 'الضالع',
    districts: [
      'الضالع',
      'قعطبة',
      'دمت',
      'الأزارق',
      'جحاف',
      'الحشاء',
      'الشعيب',
      'الحصين',
      'جبن',
    ],
  ),
  Province(
    id: 'shabwah',
    name: 'شبوة',
    districts: [
      'عتق',
      'بيحان',
      'عسيلان',
      'عين',
      'مرخة العليا',
      'مرخة السفلى',
      'نصاب',
      'حطيب',
      'الصعيد',
      'الروضة',
      'حبان',
      'ميفعة',
      'الرضوم',
      'دعر',
      'جردان',
      'الطلح',
      'عرماء',
    ],
  ),
  Province(
    id: 'hadramout',
    name: 'حضرموت',
    districts: [
      'المكلا',
      'أرياف المكلا',
      'الشحر',
      'غيل باوزير',
      'غيل بن يمين',
      'الدين',
      'حجر',
      'بروم وميفع',
      'الريدة وقصيعر',
      'قصيعر',
      'سيئون',
      'تريم',
      'شبام',
      'القطن',
      'وادي العين',
      'حورة',
      'حريضة',
      'عمد',
      'رخية',
      'السوم',
      'ثمود',
      'رماه',
      'القف',
      'زمخ ومنوخ',
      'ساه',
      'دوعن',
      'الضليعة',
      'يبعث',
      'حجر الصيعر',
      'العبر',
    ],
  ),
  Province(
    id: 'almahrah',
    name: 'المهرة',
    districts: [
      'الغيضة',
      'شحن',
      'حات',
      'حوف',
      'سيحوت',
      'المسيلة',
      'قشن',
      'حصوين',
      'منعر',
    ],
  ),
  Province(
    id: 'socotra',
    name: 'أرخبيل سقطرى',
    districts: [
      'حديبو',
      'قلنسية وعبد الكوري',
    ],
  ),
  Province(
    id: 'marib',
    name: 'مأرب',
    districts: [
      'مدينة مأرب',
      'مأرب (المديرية)',
      'الوادي',
      'صرواح',
      'مجزر',
      'مدغل الجدعان',
      'رغوان',
      'حريب',
      'العبدية',
      'ماهلية',
      'رحبة',
      'الجوبة',
      'جبل مراد',
      'حريب القراميش',
    ],
  ),
  Province(
    id: 'taiz',
    name: 'تعز',
    districts: [
      'القاهرة',
      'المظفر',
      'صالة',
      'التعزية',
      'صبر الموادم',
      'المشرعة والحدنان',
      'المعافر',
      'الشمايتين (التربة)',
      'المواسط',
      'الصلو',
      'حيفان',
      'المسراخ',
      'جبل حبشي',
      'مقبنة',
      'شرعب الرونة',
      'شرعب السلام',
      'موزع',
      'الوازعية',
      'ذوباب (باب المندب)',
      'المخا',
      'الخوخة',
      'السياني',
      'سامع',
    ],
  ),
];

// ============================================
// Networks
// ============================================

class Network {
  final String id;
  final String name;
  final String color;
  final String bgColor;
  final String emoji;

  const Network({
    required this.id,
    required this.name,
    required this.color,
    required this.bgColor,
    required this.emoji,
  });
}

const List<Network> NETWORKS = [
  Network(
    id: 'apple-net',
    name: 'Apple Net',
    color: '#1B7A3D',
    bgColor: '#E8F5E9',
    emoji: '🍎',
  ),
  Network(
    id: 'al-faris-net',
    name: 'Al-Faris Net',
    color: '#FF9500',
    bgColor: '#FFF3E0',
    emoji: '⚔️',
  ),
  Network(
    id: 'hi-net',
    name: 'Hi-Net',
    color: '#007AFF',
    bgColor: '#E3F2FD',
    emoji: '📡',
  ),
  Network(
    id: 'bashib-net',
    name: 'BASHIB NET',
    color: '#AF52DE',
    bgColor: '#F3E5F5',
    emoji: '🔥',
  ),
];

// ============================================
// Card Tiers
// ============================================

class CardTier {
  final String tier;
  final int price;
  final String data;
  final int duration;
  final String icon;

  const CardTier({
    required this.tier,
    required this.price,
    required this.data,
    required this.duration,
    required this.icon,
  });
}

const List<CardTier> CARD_TIERS = [
  CardTier(tier: '200', price: 200, data: '800 ميجابايت', duration: 2, icon: '🟢'),
  CardTier(tier: '300', price: 300, data: '1 جيجابايت', duration: 3, icon: '🔵'),
  CardTier(tier: '500', price: 500, data: '2 جيجابايت', duration: 5, icon: '🟡'),
  CardTier(tier: '1000', price: 1000, data: '4 جيجابايت', duration: 10, icon: '🔴'),
  CardTier(tier: '2000', price: 2000, data: '8 جيجابايت', duration: 15, icon: '🟣'),
];

// ============================================
// Helper Functions
// ============================================

/// Returns the list of district names for a given province ID.
/// Returns an empty list if the province is not found.
List<String> getDistricts(String provinceId) {
  final province = PROVINCES.where((p) => p.id == provinceId).firstOrNull;
  return province?.districts.toList() ?? [];
}

/// Generates a WhatsApp click-to-chat link.
/// [phone] should be in international format without '+' (e.g. 967774146432).
String generateWhatsAppLink(String phone, String message) {
  return 'https://wa.me/$phone?text=${Uri.encodeComponent(message)}';
}

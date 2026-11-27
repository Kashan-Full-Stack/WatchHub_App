import '../models/watch.dart';
import '../models/review.dart';

final List<Watch> dummyWatches = [
  Watch(
    id: 'w1',
    name: 'Meridian Chronograph',
    brand: 'Aurelius',
    type: 'Chronograph',
    price: 890,
    imageUrl: 'https://images.unsplash.com/photo-1524805444758-089113d48a6d',
    gallery: [
      'https://images.unsplash.com/photo-1524805444758-089113d48a6d',
      'https://images.unsplash.com/photo-1522312346375-d1a52e2b99b3',
    ],
    description:
        'A precision chronograph housed in brushed stainless steel, built for those who value both form and function on the wrist.',
    specifications: {
      'Case Material': 'Stainless Steel',
      'Movement': 'Automatic',
      'Water Resistance': '100m',
      'Strap': 'Leather',
    },
    stock: 12,
    rating: 4.6,
    reviewCount: 128,
    isFeatured: true,
  ),
  Watch(
    id: 'w2',
    name: 'Nocturne Diver',
    brand: 'Kestrel',
    type: 'Diver',
    price: 650,
    imageUrl: 'https://images.unsplash.com/photo-1547996160-81dfa63595aa',
    gallery: [
      'https://images.unsplash.com/photo-1547996160-81dfa63595aa',
      'https://images.unsplash.com/photo-1533139502658-0198f920d8e8',
    ],
    description:
        'Built for the deep, the Nocturne Diver combines a unidirectional bezel with a luminous dial for confident timekeeping underwater.',
    specifications: {
      'Case Material': 'Titanium',
      'Movement': 'Quartz',
      'Water Resistance': '300m',
      'Strap': 'Rubber',
    },
    stock: 8,
    rating: 4.4,
    reviewCount: 74,
    isFeatured: true,
  ),
  Watch(
    id: 'w3',
    name: 'Solstice Smart',
    brand: 'Pulseline',
    type: 'Smart',
    price: 320,
    imageUrl: 'https://images.unsplash.com/photo-1508685096489-7aacd43bd3b1',
    gallery: [
      'https://images.unsplash.com/photo-1508685096489-7aacd43bd3b1',
    ],
    description:
        'A smartwatch that tracks your health metrics without compromising on classic aesthetics.',
    specifications: {
      'Case Material': 'Aluminum',
      'Movement': 'Digital',
      'Battery Life': '7 days',
      'Strap': 'Silicone',
    },
    stock: 20,
    rating: 4.2,
    reviewCount: 203,
    isFeatured: false,
  ),
  Watch(
    id: 'w4',
    name: 'Heritage Classic',
    brand: 'Aurelius',
    type: 'Dress',
    price: 1150,
    imageUrl: 'https://images.unsplash.com/photo-1587836374828-4dbafa94cf0e',
    gallery: [
      'https://images.unsplash.com/photo-1587836374828-4dbafa94cf0e',
    ],
    description:
        'A minimalist dress watch inspired by mid-century design, finished with a domed sapphire crystal.',
    specifications: {
      'Case Material': 'Rose Gold Plated',
      'Movement': 'Automatic',
      'Water Resistance': '30m',
      'Strap': 'Calfskin Leather',
    },
    stock: 5,
    rating: 4.8,
    reviewCount: 56,
    isFeatured: true,
  ),
  Watch(
    id: 'w5',
    name: 'Voyager GMT',
    brand: 'Kestrel',
    type: 'GMT',
    price: 980,
    imageUrl: 'https://images.unsplash.com/photo-1548171915-e79a380a2a4b',
    gallery: [
      'https://images.unsplash.com/photo-1548171915-e79a380a2a4b',
    ],
    description:
        'Track two time zones at once — designed for the frequent flyer who never wants to miss a beat.',
    specifications: {
      'Case Material': 'Stainless Steel',
      'Movement': 'Automatic GMT',
      'Water Resistance': '100m',
      'Strap': 'Steel Bracelet',
    },
    stock: 0,
    rating: 4.5,
    reviewCount: 91,
    isFeatured: false,
  ),
  Watch(
    id: 'w6',
    name: 'Aria Minimal',
    brand: 'Pulseline',
    type: 'Dress',
    price: 240,
    imageUrl: 'https://images.unsplash.com/photo-1495856458515-0637185db551',
    gallery: [
      'https://images.unsplash.com/photo-1495856458515-0637185db551',
    ],
    description:
        'Clean lines, a slim profile, and a mesh strap make Aria Minimal an everyday essential.',
    specifications: {
      'Case Material': 'Stainless Steel',
      'Movement': 'Quartz',
      'Water Resistance': '50m',
      'Strap': 'Mesh',
    },
    stock: 30,
    rating: 4.1,
    reviewCount: 44,
    isFeatured: false,
  ),
];

final List<Review> dummyReviews = [
  Review(
    id: 'r1',
    watchId: 'w1',
    userName: 'Ahmed R.',
    rating: 5,
    comment:
        'Exceptional build quality and the chronograph function is buttery smooth. Worth every rupee.',
    date: DateTime(2026, 5, 12),
    helpfulCount: 14,
  ),
  Review(
    id: 'r2',
    watchId: 'w1',
    userName: 'Sana K.',
    rating: 4,
    comment:
        'Great watch overall, though the strap took a few days to break in comfortably.',
    date: DateTime(2026, 4, 2),
    helpfulCount: 6,
  ),
  Review(
    id: 'r3',
    watchId: 'w2',
    userName: 'Bilal M.',
    rating: 5,
    comment:
        'Took it diving to 20m with zero issues. Lume lasts the whole night too.',
    date: DateTime(2026, 6, 1),
    helpfulCount: 9,
  ),
  Review(
    id: 'r4',
    watchId: 'w4',
    userName: 'Fatima H.',
    rating: 5,
    comment:
        'Elegant enough for the office and formal events alike. My favourite purchase this year.',
    date: DateTime(2026, 3, 18),
    helpfulCount: 21,
  ),
];

final List<String> brands = [
  'All',
  'Aurelius',
  'Kestrel',
  'Pulseline',
];

final List<String> watchTypes = [
  'All',
  'Chronograph',
  'Diver',
  'Smart',
  'Dress',
  'GMT',
];

final List<Map<String, String>> faqItems = [
  {
    'q': 'How long does shipping take?',
    'a':
        'Standard shipping takes 3-5 business days within the country. Express options are available at checkout.',
  },
  {
    'q': 'What is your return policy?',
    'a':
        'You may return any unworn watch in its original packaging within 14 days of delivery for a full refund.',
  },
  {
    'q': 'Do watches come with a warranty?',
    'a':
        'Every WatchHub timepiece includes a 2-year manufacturer warranty covering movement defects.',
  },
  {
    'q': 'Can I track my order?',
    'a':
        'Yes, once your order ships you can track it in real time from the Order History section of your profile.',
  },
];

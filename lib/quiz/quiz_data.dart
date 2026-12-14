import 'dart:math';

class QuizQuestion {
  const QuizQuestion({
    required this.question,
    required this.choices,
    required this.correctAnswerIndex,
    required this.explanation,
  });

  final String question;
  final List<String> choices;
  final int correctAnswerIndex;
  final String explanation;

  QuizQuestion shuffled([Random? random]) {
    final indexed = choices.asMap().entries.toList()..shuffle(random ?? Random());
    final newChoices = indexed.map((e) => e.value).toList();
    final newAnswerIndex = indexed.indexWhere((e) => e.key == correctAnswerIndex);
    return QuizQuestion(
      question: question,
      choices: newChoices,
      correctAnswerIndex: newAnswerIndex,
      explanation: explanation,
    );
  }
}

List<QuizQuestion> quizBankForLevel(int level) {
  switch (level) {
    case 1:
      return _level1Questions;
    case 2:
      return _level2Questions;
    case 3:
    default:
      return _level3Questions;
  }
}

const List<QuizQuestion> _level1Questions = [
  QuizQuestion(
    question: 'Apa tujuan utama dari kewirausahaan?',
    choices: [
      'Meniru bisnis orang lain tanpa inovasi',
      'Menciptakan nilai tambah dan peluang usaha',
      'Menunggu pekerjaan dari pemerintah',
      'Menghindari semua bentuk risiko',
    ],
    correctAnswerIndex: 1,
    explanation: 'Kewirausahaan berfokus menciptakan nilai tambah dan peluang usaha baru.',
  ),
  QuizQuestion(
    question: 'Berikut ini yang termasuk ciri-ciri seorang wirausahawan adalah...',
    choices: [
      'Takut mencoba hal baru',
      'Bergantung pada orang lain',
      'Berani mengambil risiko secara terukur',
      'Mudah menyerah saat gagal',
    ],
    correctAnswerIndex: 2,
    explanation: 'Wirausahawan berani mengambil risiko yang sudah diperhitungkan.',
  ),
  QuizQuestion(
    question: 'Sikap yang harus dimiliki wirausaha dalam menjalankan usahanya adalah...',
    choices: [
      'Malas belajar hal baru',
      'Tidak peduli dengan pelanggan',
      'Disiplin, jujur, dan bertanggung jawab',
      'Mengutamakan keuntungan tanpa kualitas',
    ],
    correctAnswerIndex: 2,
    explanation: 'Disiplin, jujur, dan tanggung jawab membangun kepercayaan pelanggan.',
  ),
  QuizQuestion(
    question: 'Contoh usaha kecil di lingkungan sekitar sekolah adalah...',
    choices: [
      'Menjual makanan ringan atau minuman sehat',
      'Mendirikan pabrik pesawat terbang',
      'Membuka bank internasional',
      'Membangun pelabuhan kargo',
    ],
    correctAnswerIndex: 0,
    explanation: 'Menjual camilan atau minuman sehat sesuai dengan skala usaha siswa.',
  ),
  QuizQuestion(
    question: 'Modal utama dalam memulai usaha bagi pemula adalah...',
    choices: [
      'Gedung bertingkat',
      'Kreativitas, niat, dan kemauan belajar',
      'Pinjaman tanpa rencana',
      'Mengikuti tren tanpa perhitungan',
    ],
    correctAnswerIndex: 1,
    explanation: 'Ide kreatif, niat kuat, dan kemauan belajar menjadi fondasi utama.',
  ),
];

const List<QuizQuestion> _level2Questions = [
  QuizQuestion(
    question: 'Apa yang dimaksud dengan biaya tetap (fixed cost) dalam usaha makanan?',
    choices: [
      'Biaya sewa tempat dan peralatan yang nilainya tetap setiap bulan',
      'Biaya pembelian keju sesuai jumlah pesanan harian',
      'Biaya kemasan kardus yang bertambah saat pesanan naik',
      'Biaya bahan baku yang berubah tiap minggu',
    ],
    correctAnswerIndex: 0,
    explanation: 'Biaya tetap tidak berubah meskipun jumlah produksi naik atau turun.',
  ),
  QuizQuestion(
    question: 'Mengapa penting mencatat pemasukan dan pengeluaran harian?',
    choices: [
      'Agar terlihat sibuk di depan pelanggan',
      'Untuk mengetahui keuntungan bersih dan mengontrol arus kas',
      'Supaya harga jual bisa dinaikkan setiap hari',
      'Hanya untuk keperluan pajangan toko',
    ],
    correctAnswerIndex: 1,
    explanation: 'Pembukuan membantu mengetahui untung-rugi dan menjaga arus kas sehat.',
  ),
  QuizQuestion(
    question: 'Strategi promosi yang efektif untuk usaha kuliner pelajar adalah...',
    choices: [
      'Membuat konten foto produk yang menarik di media sosial',
      'Menunggu pembeli datang tanpa memberi informasi menu',
      'Menghapus daftar harga dari menu',
      'Mengurangi kualitas bahan agar lebih murah',
    ],
    correctAnswerIndex: 0,
    explanation: 'Visual produk yang menarik dan jelas meningkatkan minat beli.',
  ),
  QuizQuestion(
    question: 'Jika harga pokok produksi satu porsi pizza Rp12.000 dan dijual Rp18.000, berapa laba kotornya?',
    choices: [
      'Rp4.000',
      'Rp5.000',
      'Rp6.000',
      'Rp8.000',
    ],
    correctAnswerIndex: 2,
    explanation: 'Laba kotor = Harga Jual (Rp18.000) - Modal (Rp12.000) = Rp6.000.',
  ),
  QuizQuestion(
    question: 'Cara terbaik menjaga pelanggan agar kembali membeli produk kita adalah...',
    choices: [
      'Menjaga kualitas rasa, kebersihan, dan pelayanan ramah',
      'Memberikan porsi berbeda setiap hari tanpa alasan',
      'Mengabaikan kritik dan saran pembeli',
      'Melayani dengan terburu-buru tanpa senyum',
    ],
    correctAnswerIndex: 0,
    explanation: 'Kualitas konsisten dan pelayanan ramah menciptakan loyalitas pelanggan.',
  ),
];

const List<QuizQuestion> _level3Questions = [
  QuizQuestion(
    question: 'Dalam memulai usaha, kegiatan mengamati kebutuhan di lingkungan sekitar disebut...',
    choices: [
      'Produksi massal',
      'Analisis pasar',
      'Pembukuan kas',
      'Pengemasan produk',
    ],
    correctAnswerIndex: 1,
    explanation: 'Analisis pasar membantu memahami kebutuhan dan daya beli target konsumen.',
  ),
  QuizQuestion(
    question: 'Apa manfaat utama memiliki keunikan produk (Unique Selling Proposition)?',
    choices: [
      'Membuat produk mudah dibedakan dan diingat dibanding pesaing',
      'Menghilangkan kebutuhan akan promosi',
      'Menjamin usaha tidak perlu evaluasi',
      'Membuat biaya produksi selalu nol',
    ],
    correctAnswerIndex: 0,
    explanation: 'Keunikan produk memberi alasan kuat bagi pembeli untuk memilih brand kita.',
  ),
  QuizQuestion(
    question: 'Apa yang harus dilakukan jika penjualan menurun dalam beberapa minggu?',
    choices: [
      'Langsung menutup usaha tanpa evaluasi',
      'Mengevaluasi rasa, harga, promosi, dan mendengar masukan pelanggan',
      'Menaikkan harga secara drastis',
      'Menyalahkan pelanggan yang tidak membeli',
    ],
    correctAnswerIndex: 1,
    explanation: 'Evaluasi menyeluruh dan umpan balik pelanggan membantu memperbaiki strategi.',
  ),
  QuizQuestion(
    question: 'Tujuan utama membuat kemasan makanan yang rapi, bersih, dan berlabel adalah...',
    choices: [
      'Melindungi produk, menjaga higienitas, dan memperkuat merek',
      'Menambah berat makanan saat ditimbang',
      'Menyulitkan pembeli membuka makanan',
      'Menghabiskan anggaran usaha',
    ],
    correctAnswerIndex: 0,
    explanation: 'Kemasan yang baik menjaga keamanan pangan sekaligus menjadi media branding.',
  ),
  QuizQuestion(
    question: 'Prinsip pengelolaan keuntungan usaha yang sehat untuk jangka panjang adalah...',
    choices: [
      'Menghabiskan seluruh keuntungan untuk belanja pribadi',
      'Memisahkan uang pribadi dan usaha, serta menyisihkan dana pengembangan',
      'Tidak perlu menabung cadangan modal',
      'Mencampur seluruh kas ke dompet harian',
    ],
    correctAnswerIndex: 1,
    explanation: 'Memisahkan keuangan usaha dan menyisihkan laba menjaga keberlanjutan bisnis.',
  ),
  QuizQuestion(
    question: 'Sikap yang tepat saat menerima komplain pelanggan tentang pesanan yang salah adalah...',
    choices: [
      'Meminta maaf dengan sopan dan segera mengganti pesanan yang benar',
      'Menolak komplain karena pesanan sudah terlanjur dibuat',
      'Meminta pelanggan membayar dua kali',
      'Mengabaikan pesan pelanggan',
    ],
    correctAnswerIndex: 0,
    explanation: 'Penanganan komplain yang cepat dan ramah menjaga reputasi usaha.',
  ),
];

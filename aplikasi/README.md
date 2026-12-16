# Haidar Shop - Flutter E-Commerce App

Aplikasi e-commerce mobile menggunakan Flutter dengan integrasi **DummyJSON API (Carts)** untuk UAS Pemrograman Mobile Lanjut.

## 🎯 Fitur Utama

### 1. **Splash Screen**
- Animasi logo dan nama aplikasi
- Auto-navigate ke Login atau Dashboard berdasarkan status login

### 2. **Login Screen**
- Autentikasi menggunakan DummyJSON Auth API (`/auth/login`)
- Penyimpanan token menggunakan `shared_preferences`
- Validasi form dengan feedback error
- Demo credentials: `emilys` / `emilyspass`

### 3. **Dashboard (Bottom Navigation)**
- **Beranda**: Statistik keranjang, aksi cepat, keranjang terbaru
- **Keranjang**: Daftar keranjang dengan pagination & pull-to-refresh
- **Profil**: Informasi user, pengaturan, logout

### 4. **CRUD Keranjang (Carts API)**
- **GET**: List keranjang (`/carts`), detail keranjang (`/carts/{id}`), keranjang user (`/carts/user/{id}`)
- **POST**: Buat keranjang baru (`/carts/add`)
- **PUT**: Update keranjang (`/carts/{id}`)
- **DELETE**: Hapus keranjang (`/carts/{id}`)

### 5. **Profile Screen**
- Tampilkan info user dari API (`/auth/me`)
- Edit profil (nama, email, username)
- Menu pengaturan (ubah password, notifikasi, bantuan, tentang)
- Logout dengan konfirmasi

## 🏗️ Arsitektur MVVM

```
lib/
├── constants/          # Konstanta aplikasi (API endpoints, colors, keys)
├── models/             # Data models (User, Cart, CartProduct)
├── services/           # API Service (HTTP requests, token management)
├── viewmodels/         # Business logic (AuthViewModel, CartViewModel)
├── views/              # UI Screens (Splash, Login, Dashboard, CartList, CartDetail, Profile)
├── widgets/            # Reusable widgets (CustomButton, CustomTextField)
└── utils/              # Theme, helpers
```

### Separation of Concerns
- **View**: Hanya tampilan, menerima state dari ViewModel
- **ViewModel**: Logika bisnis, mengelola state, berkomunikasi dengan Service
- **Service**: Komunikasi dengan REST API, penyimpanan lokal

## 📦 Dependencies

```yaml
dependencies:
  flutter:
    sdk: flutter
  http: ^1.2.0              # HTTP requests
  shared_preferences: ^2.2.2 # Local token storage
  provider: ^6.1.1          # State management (MVVM)
  intl: ^0.19.0             # Formatting
  cached_network_image: ^3.3.1 # Image caching
  flutter_secure_storage: ^9.0.0 # Secure storage
```

## 🚀 Cara Menjalankan

### Prasyarat
- Flutter SDK 3.13+
- Dart SDK 3.13+
- Android Studio / VS Code
- Emulator atau device fisik

### Instalasi
```bash
# Clone / buka project
cd "D:/UAS Pemrograman Mobile Lanjut/aplikasi"

# Install dependencies
flutter pub get

# Jalankan aplikasi
flutter run
```

### Build APK
```bash
# Debug APK
flutter build apk --debug

# Release APK
flutter build apk --release
```

## 🔐 API Endpoints (DummyJSON)

| Endpoint | Method | Deskripsi |
|----------|--------|-----------|
| `/auth/login` | POST | Login user |
| `/auth/me` | GET | Get current user (requires token) |
| `/carts` | GET | List all carts |
| `/carts/{id}` | GET | Get cart by ID |
| `/carts/add` | POST | Create new cart |
| `/carts/{id}` | PUT | Update cart |
| `/carts/{id}` | DELETE | Delete cart |
| `/carts/user/{id}` | GET | Get user's carts |

## 🎨 Theme & Design

- **Primary Color**: Green (#2E7D32) - Haidar Shop brand
- **Material 3** design system
- **Responsive** layout untuk berbagai ukuran layar
- **Custom widgets** untuk konsistensi UI

## 📱 Screenshots Flow

```
Splash Screen → Login → Dashboard (Home/Cart/Profile)
                    ↓
              Cart List → Cart Detail
                    ↓
              Profile → Settings → Logout
```

## 👥 Demo Credentials (DummyJSON)

| Username | Password |
|----------|----------|
| emilys | emilyspass |
| michaelw | michaelwpass |
| sophieb | sophiebpass |

## 📄 License

Project ini dibuat untuk keperluan UAS Pemrograman Mobile Lanjut.
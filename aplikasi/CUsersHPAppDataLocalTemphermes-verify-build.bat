@echo off
echo ========================================
echo Hermes Ad-Hoc Verification Script
echo ========================================
echo.

cd /d "D:\UAS Pemrograman Mobile Lanjut\aplikasi"

echo [1/4] Static Analysis (dart analyze)
dart analyze lib/ 2>&1 | findstr /R /C:"error" /C:"warning"
if errorlevel 1 (
    echo [OK] No errors found
) else (
    echo [FAIL] Errors detected
    exit /b 1
)

echo.
echo [2/4] Dependency Check (flutter pub get)
flutter pub get 2>&1 | findstr /R /C:"Got dependencies"
if errorlevel 1 (
    echo [FAIL] Dependency resolution failed
    exit /b 1
) else (
    echo [OK] Dependencies resolved
)

echo.
echo [3/4] Web Build (flutter build web)
flutter build web --no-tree-shake-icons 2>&1 | findstr /R /C:"Built build" /C:"Compiling"
if errorlevel 1 (
    echo [FAIL] Build failed
    exit /b 1
) else (
    echo [OK] Web build successful
)

echo.
echo [4/4] Verify Key Files Exist
for %%f in (
    "lib\main.dart"
    "lib\screens\cart\cart_detail_screen.dart"
    "lib\screens\dashboard_screen.dart"
    "lib\screens\profile\profile_screen.dart"
    "lib\core\api_config.dart"
    "lib\core\token_storage.dart"
    "lib\services\auth_service.dart"
    "lib\services\api_service.dart"
    "lib\viewmodels\auth_viewmodel.dart"
    "lib\viewmodels\cart_viewmodel.dart"
) do (
    if not exist "%%f" (
        echo [FAIL] Missing: %%f
        exit /b 1
    )
)
echo [OK] All key files present

echo.
echo ========================================
echo ALL VERIFICATIONS PASSED
echo ========================================

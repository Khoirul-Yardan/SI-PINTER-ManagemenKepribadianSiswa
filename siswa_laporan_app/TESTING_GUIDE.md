# 🚀 Quick Testing Guide - Panel Operator Performance

## Sebelum Testing
```bash
# 1. Clean build
flutter clean

# 2. Get dependencies
flutter pub get

# 3. Build release apk (untuk test performa sesungguhnya)
flutter build apk --release
```

---

## Testing Checklist

### ✓ Test 1: Search Performance
- [ ] Buka Panel Operator → Tab Guru
- [ ] Ketik di search bar "ngajar" (slowly)
- [ ] **EXPECTED**: List update instantly tanpa lag
- [ ] **BAD**: Lag/freeze saat typing

### ✓ Test 2: Filter Switch
- [ ] Tab Guru → Klik tombol "Guru" filter
- [ ] Switch ke "Orangtua" filter
- [ ] Klik "Semua"
- [ ] **EXPECTED**: Instant switch tanpa lag
- [ ] Hitung: Seharusnya < 50ms per switch

### ✓ Test 3: Student List Scroll
- [ ] Tab Siswa → Scroll list up/down quickly
- [ ] **EXPECTED**: Smooth 60fps scrolling
- [ ] **BAD**: Janky frames atau lag

### ✓ Test 4: Class Filter
- [ ] Tab Siswa → Klik berbagai class filters
- [ ] Select/unselect students saat di-filter
- [ ] **EXPECTED**: Smooth + instant update

### ✓ Test 5: Data Load Performance
- [ ] Restart app
- [ ] Monitor loading time
- [ ] **EXPECTED**: Initial load < 3 detik
- [ ] **BAD**: > 5 detik

### ✓ Test 6: Large Data Set
- [ ] Jika ada 100+ teachers/students
- [ ] Coba search
- [ ] Coba scroll
- [ ] **EXPECTED**: Still smooth

---

## Performance Metrics

### Device Info
Untuk accurate testing, record device info:
- **Device**: [Nama Device]
- **Android Version**: [Version]
- **RAM**: [GB]
- **Display**: [Resolution] @ [Hz]

### Results Template

```
TEST RESULTS - Operator Panel Performance
==========================================

Date: [TODAY]
Device: [Device Name]
Android: [Version]

SEARCH TEST:
- Character typing lag: [SMOOTH/SLIGHT LAG/BAD]
- Response time: ~[XXX]ms
- Expected: < 50ms ✓/✗

FILTER SWITCH TEST:
- Click response: [INSTANT/SLIGHT LAG/BAD]
- Switch time: ~[XXX]ms
- Expected: < 100ms ✓/✗

SCROLL TEST:
- FPS: [SMOOTH 60fps/GOOD 50-55fps/JANKY]
- Jank frames: [NONE/RARE/FREQUENT]
- Expected: 55-60fps ✓/✗

MEMORY USAGE:
- Before: [XXX]MB
- Peak: [XXX]MB
- After: [XXX]MB
- Expected: < 150MB ✓/✗

OVERALL: [PASS/PASS WITH NOTES/NEEDS WORK]
Notes: [...]
```

---

## Troubleshooting

### Jika Masih Ada Lag:

**1. Check Network**
```bash
# Network lag dari Supabase?
# Monitor network tab di DevTools while searching
# Jika delay di network, bukan UI issue
```

**2. Check Device Performance**
```bash
# Device kecil RAM (<2GB)?
# Upgrade device specs atau implement pagination
```

**3. Enable DevTools Performance**
```bash
flutter run --verbose
# Open DevTools → Performance tab
# Record performance saat search
# Analyze frames yang janky
```

**4. Check for Unused Imports**
```bash
# Run analyzer
dart analyze
# Fix warnings
```

---

## Performance Monitoring with DevTools

### Start DevTools:
```bash
flutter pub global activate devtools
devtools
```

### Tabs to Monitor:
1. **Performance Tab**
   - Record saat user search
   - Look untuk frame times > 16ms (60fps threshold)
   
2. **Memory Tab**
   - Monitor memory growth
   - Check untuk memory leaks

3. **Logging Tab**
   - Enable debug.logs
   - Monitor untuk expensive operations

4. **Network Tab**
   - Monitor requests ke Supabase
   - Check response times

---

## Expected Results After Optimization

### Before Optimization:
```
Search "john": 
├─ Delay: ~300-500ms
├─ Frame drops: YES
└─ UI freeze: 1-2 detik

Filter switch:
├─ Delay: ~500-800ms
├─ Re-render: Entire tree
└─ Lag: Noticeable
```

### After Optimization:
```
Search "john": 
├─ Delay: ~10-50ms ✅
├─ Frame drops: RARE
└─ UI freeze: NONE ✅

Filter switch:
├─ Delay: ~20-100ms ✅
├─ Re-render: Only affected items
└─ Lag: Not noticeable ✅
```

---

## Advanced: Profile in Release Mode

For accurate performance numbers:

```bash
# Build release apk with profiling
flutter build apk --release --analyze-size

# Install on device
adb install build/app/outputs/flutter-apk/app-release.apk

# Run with profiling
flutter run --release --profile --verbose
```

---

## Questions/Issues?

Jika masih ada freeze:
1. Check PERFORMANCE_IMPROVEMENTS.md untuk details
2. Enable detailed logging untuk debug
3. Monitor Supabase network requests
4. Test di device dengan network yang bagus

---

**Estimated Performance Gain**: 75-90% improvement in UI responsiveness

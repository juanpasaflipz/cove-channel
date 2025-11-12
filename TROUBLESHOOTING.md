# 🔧 Cove - Troubleshooting Guide

## ✅ Project Structure Verification

Your Cove project should have this structure:

```
Cove/
├── Cove.xcodeproj/
│   └── project.pbxproj          ✓ Xcode project file
│
├── Cove/
│   ├── CoveApp.swift            ✓ Main app entry
│   ├── Info.plist               ✓ App permissions
│   │
│   ├── Models/
│   │   ├── Identity.swift       ✓ Crypto identity
│   │   ├── Message.swift        ✓ Messages & events
│   │   └── Contact.swift        ✓ Contacts
│   │
│   ├── Managers/
│   │   ├── MessageManager.swift    ✓ Main coordinator
│   │   ├── BluetoothManager.swift  ✓ Bluetooth mesh
│   │   ├── NostrClient.swift       ✓ Nostr protocol
│   │   └── CryptoManager.swift     ✓ Crypto ops
│   │
│   ├── Views/
│   │   ├── ContentView.swift       ✓ Main UI
│   │   ├── ConversationView.swift  ✓ Chat screen
│   │   ├── ContactsView.swift      ✓ Contact list
│   │   ├── SettingsView.swift      ✓ Settings
│   │   └── MessageBubble.swift     ✓ Message UI
│   │
│   ├── Assets.xcassets/
│   │   ├── Contents.json
│   │   └── AppIcon.appiconset/
│   │       └── Contents.json
│   │
│   └── Preview Content/
│       └── Preview Assets.xcassets/
│           └── Contents.json
│
└── README.md                    ✓ This guide
```

**Total Files**: 13 Swift files + 1 plist + 3 JSON config files

---

## 🚀 First Time Setup

### Step 1: Open Project

```bash
cd Cove
open Cove.xcodeproj
```

**What you should see**:
- Xcode opens
- Project navigator shows "Cove" folder
- All files organized in folders

### Step 2: Configure Signing

1. Click "Cove" at the top of the navigator
2. Select "Cove" target
3. Go to "Signing & Capabilities" tab
4. Select your Team from dropdown

**If you see errors**:
- "No team selected" → Add your Apple ID in Xcode Preferences
- "Signing certificate unavailable" → Install Xcode Command Line Tools

### Step 3: Select Device

In the toolbar:
- Click device selector (next to "Cove")
- Choose:
  - Your physical iPhone/iPad, OR
  - Any simulator (iPhone 14 Pro recommended)

### Step 4: Build & Run

Press **⌘+R** (or click Run button)

**First build takes longer** (~2-3 minutes)
- Xcode is indexing
- Building dependencies
- Preparing simulator

---

## ❗ Common Issues

### Issue: "Cannot find CoveApp in scope"

**Cause**: Xcode hasn't indexed the project yet

**Solution**:
1. Wait for indexing to complete (watch progress bar)
2. Clean build: ⌘+Shift+K
3. Build again: ⌘+B

### Issue: "No such module 'SwiftUI'"

**Cause**: Wrong deployment target

**Solution**:
1. Project Settings → General
2. Set "Minimum Deployments" to iOS 16.0 or later

### Issue: "Command CodeSign failed"

**Cause**: Signing not configured

**Solution**:
1. Go to Signing & Capabilities
2. Check "Automatically manage signing"
3. Select your team

### Issue: "Bundle identifier is not available"

**Cause**: Bundle ID already used

**Solution**:
1. Change bundle ID to something unique
2. Example: `com.yourname.cove`
3. In Signing & Capabilities → Bundle Identifier

### Issue: "Development team not found"

**Cause**: No Apple ID in Xcode

**Solution**:
1. Xcode → Settings → Accounts
2. Click + to add Apple ID
3. Sign in with your account
4. Return to project and select team

### Issue: Simulator crashes on launch

**Cause**: Permissions not handled

**Solution**:
- Reset simulator: Device → Erase All Content and Settings
- Rebuild: ⌘+Shift+K then ⌘+R

### Issue: "Bluetooth permission dialog doesn't appear"

**Cause**: Simulator limitation

**Solution**:
- Bluetooth testing requires physical device
- Nostr still works in simulator

---

## 🔍 Verification Steps

### Verify Project Loads

1. Open Xcode
2. All folders visible in navigator
3. No red (missing) files
4. Build succeeds (⌘+B)

### Verify App Runs

1. Launch on simulator/device
2. See 3 tabs: Messages, Contacts, Settings
3. Go to Settings
4. See your public key

### Verify Nostr Works

1. Connect device to internet
2. Check Settings → Nostr should show "Connected"
3. Add a contact's public key
4. Send a test message

### Verify Bluetooth Works (Physical Device Only)

1. Build on two devices
2. Keep them close
3. Settings → Bluetooth should show "Connected"
4. Send a test message

---

## 🐛 Debug Tips

### Enable Detailed Logging

Look for emoji-coded logs in Xcode console:
- 🔵 = Bluetooth operations
- 🌐 = Nostr operations
- ✅ = Success
- ❌ = Error

### Check Console Output

View → Debug Area → Show Debug Area (⌘+Shift+Y)

**Common messages**:
```
✅ Loaded existing identity: abc123...
🔵 Started advertising on Bluetooth mesh
🌐 Connecting to Nostr relay: wss://relay.damus.io
```

### Clean Build Folder

If strange errors:
1. Product → Clean Build Folder (⌘+Shift+K)
2. Close Xcode
3. Delete ~/Library/Developer/Xcode/DerivedData/Cove-*
4. Reopen and rebuild

### Reset Simulator

If simulator issues:
1. Device → Erase All Content and Settings
2. Rebuild app

---

## 📝 Quick Fixes

### Missing Files?

**Check**:
```bash
cd Cove
find . -name "*.swift" -type f | wc -l
```

Should show: **13**

If not, re-download the project.

### Project Won't Open?

**Try**:
1. Right-click Cove.xcodeproj
2. Show Package Contents
3. Check project.pbxproj exists
4. If not, re-download

### Build Takes Forever?

**Solutions**:
- First build is slow (normal)
- Close other apps
- Disable "Build for Active Architecture Only" in Debug

### Xcode Crashes?

**Solutions**:
- Update to latest Xcode
- Restart Mac
- Check available disk space (need 10GB+)

---

## 🎯 Testing Checklist

Before considering project "working":

**Basic**:
- [ ] Project opens in Xcode
- [ ] No red (missing) files
- [ ] Build succeeds (⌘+B)
- [ ] App launches on simulator
- [ ] All 3 tabs visible

**Functionality**:
- [ ] Settings shows your public key
- [ ] Can add a contact
- [ ] Can open conversation view
- [ ] Can type a message
- [ ] Nostr shows "Connected" status

**Advanced** (requires 2 physical devices):
- [ ] Bluetooth connects between devices
- [ ] Messages send via Bluetooth
- [ ] Messages send via Nostr
- [ ] Both transports work simultaneously

---

## 🆘 Still Having Issues?

### Step 1: Verify File Count

```bash
cd Cove
find Cove -name "*.swift" -type f
```

Should list 13 files.

### Step 2: Verify Project File

```bash
cat Cove.xcodeproj/project.pbxproj | grep "Cove"
```

Should show many "Cove" references.

### Step 3: Try Fresh Start

1. Close Xcode
2. Delete the Cove folder
3. Re-download/extract
4. Open again

### Step 4: Check Requirements

- [ ] macOS 12.0 or later
- [ ] Xcode 14.0 or later
- [ ] iOS 16.0+ device/simulator
- [ ] 10GB+ free disk space
- [ ] Active internet connection

---

## 📞 Getting Help

### Information to Provide

When asking for help, include:

1. **Your setup**:
   - macOS version
   - Xcode version
   - Testing on simulator or device?

2. **The error**:
   - Exact error message
   - Screenshot if possible
   - Console output

3. **What you tried**:
   - Steps taken
   - What didn't work

### Resources

- **README.md** - Main documentation
- **Apple Forums** - developer.apple.com/forums
- **Stack Overflow** - Tag with `swiftui` and `xcode`

---

## ✅ Success Indicators

**You're all set when**:

✅ Xcode opens project without errors
✅ Build succeeds (green checkmark)
✅ App launches and shows 3 tabs
✅ Settings displays your public key
✅ Console shows connection logs (🔵🌐)

**Then you can**:
- Start customizing
- Test features
- Prepare for App Store
- Deploy to users

---

## 🎉 Working Now?

Great! Here's what to do next:

1. **Customize** - Change colors, add features
2. **Test** - Try on physical device
3. **Polish** - Add app icon, improve UI
4. **Submit** - Follow App Store guidelines
5. **Launch** - Share with the world!

---

**Cove - Your private channel, everywhere** 🌊

*No accounts. No servers. No censorship.*

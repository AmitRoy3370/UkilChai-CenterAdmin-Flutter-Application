// UpdateProfile.dart — Center Admin form with Photon location search
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:advocatechaicenteradmin/Auth/AuthService.dart';
import 'package:advocatechaicenteradmin/ProfilePage/ProfileMenuPage.dart';
import 'package:advocatechaicenteradmin/Utils/BaseURL.dart' as baseURL;

class _LocationSuggestion {
  final String displayName;
  final double lat;
  final double lng;

  const _LocationSuggestion({
    required this.displayName,
    required this.lat,
    required this.lng,
  });
}

class UpdateProfile extends StatefulWidget {
  const UpdateProfile({super.key});

  @override
  State<UpdateProfile> createState() => _UpdateProfileState();
}

class _UpdateProfileState extends State<UpdateProfile> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController fullNameController = TextEditingController();
  final TextEditingController oldNameController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController oldPasswordController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController locationTextController = TextEditingController();

  bool _showPassword = false;
  bool _showOldPassword = false;

  File? pickedImage;
  Uint8List? webImageBytes;
  double latitude = 0.0;
  double longitude = 0.0;

  bool loading = true;
  bool isUpdating = false;

  final FocusNode _oldNameFocus = FocusNode();
  final FocusNode _nameFocus = FocusNode();
  final FocusNode _fullNameFocus = FocusNode();
  final FocusNode _oldPasswordFocus = FocusNode();
  final FocusNode _newPasswordFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();

  // Photon location search state
  List<_LocationSuggestion> _locationSuggestions = [];
  bool _isSearchingLocation = false;
  bool _showLocationSuggestions = false;

  // Center Admin districts & lists
  List<String> selectedDistricts = [];
  List<String> admins = [];
  List<String> advocates = [];

  final List<String> bangladeshDistricts = [
    "Bagerhat", "Bandarban", "Barguna", "Barisal", "Bhola", "Bogura",
    "Brahmanbaria", "Chandpur", "Chapainawabganj", "Chattogram", "Chuadanga",
    "Cox's Bazar", "Cumilla", "Dhaka", "Dinajpur", "Faridpur", "Feni",
    "Gaibandha", "Gazipur", "Gopalganj", "Habiganj", "Jamalpur", "Jashore",
    "Jhalokathi", "Jhenaidah", "Joypurhat", "Khagrachari", "Khulna",
    "Kishoreganj", "Kurigram", "Kushtia", "Lakshmipur", "Lalmonirhat",
    "Madaripur", "Magura", "Manikganj", "Meherpur", "Moulvibazar",
    "Munshiganj", "Mymensingh", "Naogaon", "Narail", "Narayanganj",
    "Narsingdi", "Natore", "Netrokona", "Nilphamari", "Noakhali", "Pabna",
    "Panchagarh", "Patuakhali", "Pirojpur", "Rajbari", "Rajshahi",
    "Rangamati", "Rangpur", "Satkhira", "Shariatpur", "Sherpur",
    "Sirajganj", "Sunamganj", "Sylhet", "Tangail",
  ];

  // ============ RESPONSIVE HELPERS ============
  bool get _isMobile => MediaQuery.of(context).size.width < 600;
  bool get _isTablet =>
      MediaQuery.of(context).size.width >= 600 &&
      MediaQuery.of(context).size.width < 1024;
  bool get _isDesktop => MediaQuery.of(context).size.width >= 1024;

  double get _maxContentWidth {
    if (_isDesktop) return 600;
    if (_isTablet) return 700;
    return double.infinity;
  }

  double get _horizontalPadding {
    if (_isDesktop) return 24;
    if (_isTablet) return 20;
    return 16;
  }

  @override
  void initState() {
    super.initState();
    loadPreviousData();
  }

  @override
  void dispose() {
    nameController.dispose();
    fullNameController.dispose();
    oldNameController.dispose();
    passwordController.dispose();
    oldPasswordController.dispose();
    emailController.dispose();
    phoneController.dispose();
    locationTextController.dispose();

    _oldNameFocus.dispose();
    _nameFocus.dispose();
    _fullNameFocus.dispose();
    _oldPasswordFocus.dispose();
    _newPasswordFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    super.dispose();
  }

  // ============ PHOTON LOCATION SEARCH ============
  Future<void> _searchLocations(String query) async {
    if (query.trim().isEmpty) {
      if (!mounted) return;
      setState(() {
        _locationSuggestions = [];
        _showLocationSuggestions = false;
      });
      return;
    }

    if (mounted) {
      setState(() {
        _isSearchingLocation = true;
        _showLocationSuggestions = true;
      });
    }

    try {
      final uri = Uri.parse(
        'https://photon.komoot.io/api/?q=${Uri.encodeComponent(query)}&limit=50',
      );
      final response = await http.get(
        uri,
        headers: {'User-Agent': 'AdvocateChaiCenterAdmin/1.0'},
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final features = data['features'] as List<dynamic>? ?? [];

        if (!mounted) return;

        setState(() {
          _locationSuggestions = features.map((feature) {
            final properties = feature['properties'] as Map<String, dynamic>?;
            final geometry = feature['geometry'] as Map<String, dynamic>?;
            final coordinates = geometry?['coordinates'] as List<dynamic>?;

            final name = (properties?['name'] ?? '').toString();
            final street = (properties?['street'] ?? '').toString();
            final city = (properties?['city'] ?? '').toString();
            final state = (properties?['state'] ?? '').toString();
            final country = (properties?['country'] ?? '').toString();

            final parts = <String>[];
            if (name.isNotEmpty) parts.add(name);
            if (street.isNotEmpty && street != name) parts.add(street);
            if (city.isNotEmpty && city != name) parts.add(city);
            if (state.isNotEmpty && state != city) parts.add(state);
            if (country.isNotEmpty) parts.add(country);

            final displayName = parts.join(', ');

            return _LocationSuggestion(
              displayName: displayName.isEmpty ? 'Unknown' : displayName,
              lat: coordinates != null && coordinates.length > 1
                  ? (coordinates[1] as num).toDouble()
                  : 0.0,
              lng: coordinates != null && coordinates.isNotEmpty
                  ? (coordinates[0] as num).toDouble()
                  : 0.0,
            );
          }).toList();
        });
      } else {
        if (mounted) {
          setState(() => _locationSuggestions = []);
        }
      }
    } catch (e) {
      if (kDebugMode) print('Photon search error: $e');
      if (mounted) {
        setState(() => _locationSuggestions = []);
      }
    } finally {
      if (mounted) {
        setState(() => _isSearchingLocation = false);
      }
    }
  }

  void _selectLocation(_LocationSuggestion place) {
    setState(() {
      locationTextController.text = place.displayName;
      latitude = place.lat;
      longitude = place.lng;
      _showLocationSuggestions = false;
      _locationSuggestions = [];
    });
    FocusScope.of(context).unfocus();
  }

  // ============ DATA LOADING ============
  Future<File?> convertBytesToFile(
    Uint8List bytes, {
    required String extension,
  }) async {
    if (kIsWeb) return null;
    final tempDir = await getTemporaryDirectory();
    final tempPath = '${tempDir.path}/profile.$extension';
    final file = File(tempPath);
    await file.writeAsBytes(bytes);
    return file;
  }

  Future<void> loadPreviousData() async {
    try {
      final token = await AuthService.getToken();
      if (token == null || token.isEmpty) {
        if (mounted) setState(() => loading = false);
        return;
      }

      final prefs = await SharedPreferences.getInstance();
      final userId = await AuthService.getUserId() ?? prefs.getString("userId");
      if (userId == null || userId.isEmpty) {
        if (mounted) setState(() => loading = false);
        return;
      }

      final response = await http.get(
        Uri.parse("${baseURL.Urls().baseURL}user/search?userId=$userId"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (mounted) {
          setState(() {
            oldNameController.text = (data["name"] ?? "").toString();
            fullNameController.text = (data["fullName"] ?? "").toString();
          });
        }

        final profileImageId = data["profileImageId"];
        if (profileImageId != null && profileImageId.toString().isNotEmpty) {
          await _loadProfileImage(profileImageId.toString(), token);
        }

        await _loadLocationData(userId, token);
        await _loadContactInfo(userId, token);
        await _loadCenterAdminData(userId, token);
      }
    } catch (e) {
      if (kDebugMode) print("Failed to load previous data: $e");
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _loadProfileImage(String profileImageId, String token) async {
    try {
      final url = "${baseURL.Urls().baseURL}user/download/$profileImageId";
      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Accept": "image/*,application/octet-stream",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
        final bytes = response.bodyBytes;
        final bool isJpeg =
            bytes.length > 4 && bytes[0] == 0xFF && bytes[1] == 0xD8;
        final bool isPng = bytes.length > 4 &&
            bytes[0] == 0x89 &&
            bytes[1] == 0x50 &&
            bytes[2] == 0x4E &&
            bytes[3] == 0x47;

        if ((isJpeg || isPng) && mounted) {
          setState(() => webImageBytes = bytes);
          final file = await convertBytesToFile(
            bytes,
            extension: isJpeg ? 'jpg' : 'png',
          );
          if (mounted) setState(() => pickedImage = file);
        }
      }
    } catch (e) {
      if (kDebugMode) print('Image load error: $e');
    }
  }

  Future<void> _loadLocationData(String userId, String token) async {
    try {
      final url = "${baseURL.Urls().baseURL}userLocation/findByUserId/$userId";
      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            locationTextController.text =
                (data["locationName"] ?? "").toString();
            final lat = data["lattitude"];
            final lng = data["longitude"];
            latitude =
                lat is num ? lat.toDouble() : double.tryParse('$lat') ?? 0.0;
            longitude =
                lng is num ? lng.toDouble() : double.tryParse('$lng') ?? 0.0;
          });
        }
      }
    } catch (e) {
      if (kDebugMode) print('Location load error: $e');
    }
  }

  Future<void> _loadContactInfo(String userId, String token) async {
    try {
      final url =
          "${baseURL.Urls().baseURL}user/contact-info/user?userId=$userId";
      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            emailController.text = (data["email"] ?? "").toString();
            phoneController.text = (data["phone"] ?? "").toString();
          });
        }
      }
    } catch (e) {
      if (kDebugMode) print('Contact load error: $e');
    }
  }

  Future<void> _loadCenterAdminData(String userId, String token) async {
    try {
      final url = "${baseURL.Urls().baseURL}center-admin/by-user/$userId";
      final response = await http.get(
        Uri.parse(url),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (mounted) {
          setState(() {
            selectedDistricts = (data["districts"] as List? ?? const [])
                .map((e) => e.toString())
                .toList();
            admins = (data["admins"] as List? ?? const [])
                .map((e) => e.toString())
                .toList();
            advocates = (data["advocates"] as List? ?? const [])
                .map((e) => e.toString())
                .toList();
          });
        }
      }
    } catch (e) {
      if (kDebugMode) print('Center admin load error: $e');
    }
  }

  // ============ IMAGE PICKER ============
  Future<void> pickImage() async {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.blue),
              title: const Text('Select from gallery'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? file =
                    await ImagePicker().pickImage(source: ImageSource.gallery);
                if (file != null) {
                  if (kIsWeb) {
                    webImageBytes = await file.readAsBytes();
                  } else {
                    pickedImage = File(file.path);
                  }
                  if (mounted) setState(() {});
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.blue),
              title: const Text('Take from camera'),
              onTap: () async {
                Navigator.pop(context);
                final XFile? file =
                    await ImagePicker().pickImage(source: ImageSource.camera);
                if (file != null) {
                  if (kIsWeb) {
                    webImageBytes = await file.readAsBytes();
                  } else {
                    pickedImage = File(file.path);
                  }
                  if (mounted) setState(() {});
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  // ============ DISTRICT DIALOG ============
  void showDistrictDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              title: const Text("Select Districts"),
              content: SizedBox(
                width: double.maxFinite,
                child: ListView(
                  children: bangladeshDistricts.map((district) {
                    return CheckboxListTile(
                      title: Text(district),
                      value: selectedDistricts.contains(district),
                      onChanged: (value) {
                        dialogSetState(() {
                          if (value == true) {
                            if (!selectedDistricts.contains(district)) {
                              selectedDistricts.add(district);
                            }
                          } else {
                            selectedDistricts.remove(district);
                          }
                        });
                        setState(() {});
                      },
                    );
                  }).toList(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Done"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _confirmDeleteDistrict(String district) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Remove District"),
        content: Text("Are you sure you want to remove $district?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Remove"),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() => selectedDistricts.remove(district));
      _showSnackBar("$district removed", Colors.green);
    }
  }

  // ============ SNACK HELPER ============
  void _showSnackBar(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(10),
      ),
    );
  }

  // ============ VALIDATION ============
  bool _validateForm() {
    if (fullNameController.text.trim().isEmpty) {
      _showSnackBar("Please enter full name", Colors.orange);
      return false;
    }
    if (oldPasswordController.text.trim().isEmpty) {
      _showSnackBar("Please enter old password", Colors.orange);
      return false;
    }
    if (locationTextController.text.trim().isEmpty) {
      _showSnackBar("Please select location", Colors.orange);
      return false;
    }
    return true;
  }

  // ============ SUBMIT FORM ============
  Future<bool> _submitForm() async {
    if (!_validateForm()) return false;

    if (mounted) setState(() => isUpdating = true);

    final String effectiveNewName = nameController.text.trim().isNotEmpty
        ? nameController.text.trim()
        : oldNameController.text.trim();

    final String effectiveNewPassword =
        passwordController.text.trim().isNotEmpty
            ? passwordController.text.trim()
            : oldPasswordController.text.trim();

    try {
      // 1) Verify identity
      final logInUri = Uri.parse("${baseURL.Urls().baseURL}auth/login");
      final logInResponse = await http.post(
        logInUri,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "userName": oldNameController.text.trim(),
          "password": oldPasswordController.text.trim(),
        }),
      );

      if (logInResponse.statusCode != 200) {
        _showSnackBar("Invalid credential", Colors.red);
        return false;
      }

      final decoded = jsonDecode(logInResponse.body);
      final String? token = decoded["token"]?.toString();
      final String? userId = decoded["userId"]?.toString();

      if (token == null || userId == null || token.isEmpty || userId.isEmpty) {
        _showSnackBar("Login failed: missing token", Colors.red);
        return false;
      }

      // 2) Update user basics (name, fullName, password, image)
      final uri = Uri.parse("${baseURL.Urls().baseURL}user/update/$userId");
      final request = http.MultipartRequest("PUT", uri);
      request.headers['Authorization'] = 'Bearer $token';

      request.fields["name"] = effectiveNewName;
      request.fields["FullName"] = fullNameController.text.trim();
      request.fields["password"] = effectiveNewPassword;

      final imageFindingUri =
          Uri.parse("${baseURL.Urls().baseURL}user/search?userId=$userId");
      final imageFindingResponse = await http.get(
        imageFindingUri,
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
      );

      if (imageFindingResponse.statusCode == 200) {
        final imageFindingData = jsonDecode(imageFindingResponse.body);
        final String? profileImageId =
            imageFindingData["profileImageId"]?.toString();
        if (profileImageId != null && profileImageId.isNotEmpty) {
          request.fields["profileImageId"] = profileImageId;
        }
      }

      if (kIsWeb && webImageBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'file',
            webImageBytes!,
            filename:
                '${effectiveNewName.isEmpty ? "profile" : effectiveNewName}.png',
            contentType: http.MediaType('image', 'png'),
          ),
        );
      } else if (!kIsWeb && pickedImage != null) {
        request.files.add(
          await http.MultipartFile.fromPath("file", pickedImage!.path),
        );
      }

      final response = await request.send();
      final responseBody = await response.stream.bytesToString();

      if (response.statusCode == 200 || response.statusCode == 201) {
        // 3) Contact info
        await _updateContactInfo(userId, token);

        // 4) Location info
        await _updateLocationInfo(userId, token);

        // 5) Center admin districts/admins/advocates
        await _updateCenterAdminInfo(userId, token);

        _showSnackBar("Profile updated successfully 🎉", Colors.green);
        return true;
      } else {
        _showSnackBar("Update failed: $responseBody", Colors.red);
        return false;
      }
    } catch (e) {
      _showSnackBar("Error: $e", Colors.red);
      return false;
    } finally {
      if (mounted) setState(() => isUpdating = false);
    }
  }

  Future<void> _updateContactInfo(String userId, String token) async {
    final contactInfoUri = Uri.parse(
        "${baseURL.Urls().baseURL}user/contact-info/user?userId=$userId");
    final response = await http.get(
      contactInfoUri,
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );

    final payload = jsonEncode({
      "userId": userId,
      "email": emailController.text.trim().isNotEmpty
          ? emailController.text.trim()
          : null,
      "phone": phoneController.text.trim().isNotEmpty
          ? phoneController.text.trim()
          : null,
    });

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final String contactInfoId = data["id"].toString();
      final updateUri = Uri.parse(
          "${baseURL.Urls().baseURL}user/contact-info/update?userId=$userId&contactInfoId=$contactInfoId");
      await http.put(
        updateUri,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: payload,
      );
    } else {
      final addUri = Uri.parse(
          "${baseURL.Urls().baseURL}user/contact-info/add?userId=$userId");
      await http.post(
        addUri,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: payload,
      );
    }
  }

  Future<void> _updateLocationInfo(String userId, String token) async {
    final locationUri = Uri.parse(
        "${baseURL.Urls().baseURL}userLocation/findByUserId/$userId");
    final response = await http.get(
      locationUri,
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );

    final payload = jsonEncode({
      "userId": userId,
      "locationName": locationTextController.text.trim(),
      "lattitude": latitude,
      "longitude": longitude,
    });

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final String locationInfoId = data["id"].toString();
      final updateUri = Uri.parse(
          "${baseURL.Urls().baseURL}userLocation/update/$locationInfoId?userId=$userId");
      await http.put(
        updateUri,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: payload,
      );
    } else {
      final addUri = Uri.parse("${baseURL.Urls().baseURL}userLocation/add");
      await http.post(
        addUri,
        headers: {
          "Authorization": "Bearer $token",
          "Content-Type": "application/json",
        },
        body: payload,
      );
    }
  }

  Future<void> _updateCenterAdminInfo(String userId, String token) async {
    final url = "${baseURL.Urls().baseURL}center-admin/by-user/$userId";
    final response = await http.get(
      Uri.parse(url),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final centerAdminId = data["id"];

      await http.put(
        Uri.parse(
            "${baseURL.Urls().baseURL}center-admin/update/$centerAdminId/$userId"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({
          "userId": userId,
          "districts": selectedDistricts,
          "admins": admins,
          "advocates": advocates,
        }),
      );
    }
  }

  // ============ UI COMPONENTS ============
  Widget _buildLocationField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey[200]!),
          ),
          child: TextField(
            controller: locationTextController,
            style: TextStyle(fontSize: _isMobile ? 14 : 16),
            decoration: InputDecoration(
              labelText: "Location",
              labelStyle: TextStyle(
                color: Colors.blue,
                fontSize: _isMobile ? 13 : 14,
              ),
              hintText: "Search your location...",
              hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
              prefixIcon: Icon(
                Icons.location_on_outlined,
                color: Colors.blue,
                size: _isMobile ? 20 : 24,
              ),
              suffixIcon: _isSearchingLocation
                  ? const Padding(
                      padding: EdgeInsets.all(14.0),
                      child: SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.blue,
                        ),
                      ),
                    )
                  : locationTextController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.clear,
                            color: Colors.grey,
                            size: 20,
                          ),
                          onPressed: () {
                            locationTextController.clear();
                            setState(() {
                              _locationSuggestions = [];
                              _showLocationSuggestions = false;
                              latitude = 0.0;
                              longitude = 0.0;
                            });
                          },
                        )
                      : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: Colors.transparent,
              contentPadding: EdgeInsets.symmetric(
                horizontal: _isMobile ? 16 : 20,
                vertical: _isMobile ? 14 : 16,
              ),
            ),
            onChanged: (value) {
              if (value.trim().length >= 2) {
                _searchLocations(value);
              } else if (value.trim().isEmpty) {
                setState(() {
                  _locationSuggestions = [];
                  _showLocationSuggestions = false;
                });
              }
            },
            onTap: () {
              if (_locationSuggestions.isNotEmpty) {
                setState(() => _showLocationSuggestions = true);
              }
            },
          ),
        ),
        if (_showLocationSuggestions && _locationSuggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            constraints: const BoxConstraints(maxHeight: 250),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: _locationSuggestions.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: Colors.grey[200],
              ),
              itemBuilder: (context, index) {
                final place = _locationSuggestions[index];
                return InkWell(
                  onTap: () => _selectLocation(place),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on,
                          color: Colors.blue,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            place.displayName,
                            style: TextStyle(
                              fontSize: _isMobile ? 13 : 14,
                              color: Colors.black87,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildDistrictSection() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.location_city, color: Colors.blue, size: 22),
              const SizedBox(width: 12),
              const Text(
                "Districts",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: Colors.blue,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: showDistrictDialog,
                child: const Text("Select"),
              ),
            ],
          ),
          if (selectedDistricts.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 34),
              child: Text(
                "No districts selected",
                style: TextStyle(fontSize: 13, color: Colors.grey[500]),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: selectedDistricts.map((d) {
                  return Chip(
                    label: Text(d),
                    deleteIconColor: Colors.blue,
                    onDeleted: () => _confirmDeleteDistrict(d),
                    backgroundColor: Colors.blue.withOpacity(0.08),
                    labelStyle: const TextStyle(color: Colors.blue),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProfileImage() {
    return Center(
      child: GestureDetector(
        onTap: pickImage,
        child: Container(
          width: _isMobile ? 90 : 110,
          height: _isMobile ? 90 : 110,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient:
                const LinearGradient(colors: [Colors.blue, Colors.blueAccent]),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (pickedImage != null && !kIsWeb)
                  Image.file(pickedImage!, fit: BoxFit.cover)
                else if (webImageBytes != null && kIsWeb)
                  Image.memory(webImageBytes!, fit: BoxFit.cover)
                else
                  Container(
                    color: Colors.white,
                    child: Icon(
                      Icons.person_add_alt_1,
                      size: _isMobile ? 40 : 50,
                      color: Colors.blue,
                    ),
                  ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  left: 0,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.blue, Colors.blueAccent],
                      ),
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(55),
                        bottomRight: Radius.circular(55),
                      ),
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? hint,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    VoidCallback? onTap,
    FocusNode? focusNode,
    FocusNode? nextFocus,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        focusNode: focusNode,
        onTap: onTap,
        textInputAction:
            nextFocus != null ? TextInputAction.next : TextInputAction.done,
        onEditingComplete: () {
          if (nextFocus != null) {
            FocusScope.of(context).requestFocus(nextFocus);
          } else {
            FocusScope.of(context).unfocus();
          }
        },
        style: TextStyle(fontSize: _isMobile ? 14 : 16),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.blue,
            fontSize: _isMobile ? 13 : 14,
          ),
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
          prefixIcon: Icon(
            icon,
            color: Colors.blue,
            size: _isMobile ? 20 : 24,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: EdgeInsets.symmetric(
            horizontal: _isMobile ? 16 : 20,
            vertical: _isMobile ? 14 : 16,
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordField({
    required TextEditingController controller,
    required String label,
    required bool isVisible,
    required VoidCallback onToggle,
    FocusNode? focusNode,
    FocusNode? nextFocus,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: TextField(
        controller: controller,
        obscureText: !isVisible,
        focusNode: focusNode,
        textInputAction:
            nextFocus != null ? TextInputAction.next : TextInputAction.done,
        onEditingComplete: () {
          if (nextFocus != null) {
            FocusScope.of(context).requestFocus(nextFocus);
          } else {
            FocusScope.of(context).unfocus();
          }
        },
        style: TextStyle(fontSize: _isMobile ? 14 : 16),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            color: Colors.blue,
            fontSize: _isMobile ? 13 : 14,
          ),
          prefixIcon: Icon(
            Icons.lock_outline,
            color: Colors.blue,
            size: _isMobile ? 20 : 24,
          ),
          suffixIcon: IconButton(
            icon: Icon(
              isVisible ? Icons.visibility : Icons.visibility_off,
              color: Colors.blue,
              size: _isMobile ? 20 : 24,
            ),
            onPressed: onToggle,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: EdgeInsets.symmetric(
            horizontal: _isMobile ? 16 : 20,
            vertical: _isMobile ? 14 : 16,
          ),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: isUpdating
            ? null
            : () async {
                FocusScope.of(context).unfocus();
                _showLoadingDialog();
                final updated = await _submitForm();
                if (mounted && Navigator.canPop(context)) {
                  Navigator.pop(context);
                }
                if (updated && mounted) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const ProfileMenuPage(),
                    ),
                  );
                }
              },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
          padding: EdgeInsets.symmetric(vertical: _isMobile ? 14 : 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 5,
        ),
        child: isUpdating
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                'Update',
                style: TextStyle(
                  fontSize: _isMobile ? 15 : 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
            ),
            SizedBox(height: 16),
            Text(
              "Updating...",
              style: TextStyle(fontSize: 16, color: Colors.blue),
            ),
            SizedBox(height: 8),
            Text(
              "Please wait",
              style: TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(
          "Update profile",
          style: TextStyle(fontSize: _isMobile ? 18 : 20),
        ),
        backgroundColor: Colors.blue,
        elevation: 0,
        centerTitle: true,
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: Colors.blue))
          : SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: _horizontalPadding,
                vertical: 16,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: _maxContentWidth),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header card
                      Container(
                        padding: EdgeInsets.all(_isMobile ? 16 : 24),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Colors.blue, Colors.blueAccent],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.blue.withOpacity(0.3),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(_isMobile ? 10 : 14),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.edit,
                                color: Colors.blue,
                                size: _isMobile ? 22 : 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Update profile',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: _isMobile ? 18 : 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Update your data',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: _isMobile ? 12 : 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Profile image
                      _buildProfileImage(),
                      const SizedBox(height: 24),

                      // Form fields
                      _buildTextField(
                        controller: oldNameController,
                        label: "Old user name",
                        icon: Icons.person_outline,
                        readOnly: true,
                        focusNode: _oldNameFocus,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: nameController,
                        label: "New User Name (optional)",
                        icon: Icons.person,
                        hint: "Leave blank to keep current",
                        focusNode: _nameFocus,
                        nextFocus: _fullNameFocus,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: fullNameController,
                        label: "New Full Name",
                        icon: Icons.badge_outlined,
                        hint: "Write your full name",
                        focusNode: _fullNameFocus,
                        nextFocus: _oldPasswordFocus,
                      ),
                      const SizedBox(height: 16),
                      _buildPasswordField(
                        controller: oldPasswordController,
                        label: "Old password",
                        isVisible: _showOldPassword,
                        onToggle: () => setState(
                          () => _showOldPassword = !_showOldPassword,
                        ),
                        focusNode: _oldPasswordFocus,
                        nextFocus: _newPasswordFocus,
                      ),
                      const SizedBox(height: 16),
                      _buildPasswordField(
                        controller: passwordController,
                        label: "New Password (optional)",
                        isVisible: _showPassword,
                        onToggle: () =>
                            setState(() => _showPassword = !_showPassword),
                        focusNode: _newPasswordFocus,
                        nextFocus: _emailFocus,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: emailController,
                        label: "Email",
                        icon: Icons.email_outlined,
                        keyboardType: TextInputType.emailAddress,
                        focusNode: _emailFocus,
                        nextFocus: _phoneFocus,
                      ),
                      const SizedBox(height: 16),
                      _buildTextField(
                        controller: phoneController,
                        label: "Mobile Number",
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        focusNode: _phoneFocus,
                      ),
                      const SizedBox(height: 16),
                      _buildLocationField(),
                      const SizedBox(height: 20),
                      _buildDistrictSection(),
                      const SizedBox(height: 30),
                      _buildSubmitButton(),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
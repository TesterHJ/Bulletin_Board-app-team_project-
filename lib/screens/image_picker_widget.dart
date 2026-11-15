import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart'; // 스토리지 추가

class ImagePickerWidget extends StatefulWidget {
  // 이제 File이 아니라 업로드 완료된 String URL을 부모에게 전달합니다.
  final Function(String?) onImageUploaded;

  const ImagePickerWidget({super.key, required this.onImageUploaded});

  @override
  State<ImagePickerWidget> createState() => _ImagePickerWidgetState();
}

class _ImagePickerWidgetState extends State<ImagePickerWidget> {
  File? _selectedImage;
  bool _isUploading = false; // 업로드 상태 표시용 변수

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _isUploading = true; // 로딩 켬
      });

      try {
        // 1. 위젯 안에서 곧바로 Storage 업로드 시작
        final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
        final storageRef = FirebaseStorage.instance.ref().child('post_images/$fileName');

        await storageRef.putFile(_selectedImage!);
        // 2. 업로드 완료 후 URL 받아오기
        final imageUrl = await storageRef.getDownloadURL();

        // 3. 부모(글쓰기 화면)에게 완성된 URL만 전달!
        widget.onImageUploaded(imageUrl);
      } catch (e) {
        debugPrint('이미지 업로드 실패: $e');
      } finally {
        setState(() {
          _isUploading = false; // 로딩 끔
        });
      }
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImage = null;
    });
    widget.onImageUploaded(null); // 부모에게도 이미지 없음을 알림
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: _isUploading ? null : _pickImage, // 업로드 중엔 터치 막기
          icon: const Icon(Icons.camera_alt_outlined, color: Colors.black54, size: 28),
        ),
        const SizedBox(width: 8),
        if (_selectedImage != null)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.file(
                  _selectedImage!,
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                ),
              ),
              // 업로드 중이면 로딩 아이콘 띄우기
              if (_isUploading)
                const Positioned.fill(
                  child: Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                )
              else
                Positioned(
                  right: -10,
                  top: -10,
                  child: IconButton(
                    icon: const Icon(Icons.cancel, color: Colors.black54, size: 20),
                    onPressed: _removeImage,
                  ),
                )
            ],
          ),
      ],
    );
  }
}
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../models/movie.dart';
import '../services/database_service.dart';

class MoviesScreen extends StatefulWidget {
  @override
  _MoviesScreenState createState() => _MoviesScreenState();
}

class _MoviesScreenState extends State<MoviesScreen> {
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _yearController = TextEditingController();
  final TextEditingController _genreController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  String? _selectedImagePath;

  List<Movie> movies = [];
  int? editingMovieId;

  @override
  void initState() {
    super.initState();
    _loadMovies();
  }

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _selectedImagePath = image.path;
      });
    }
  }

  Future<void> _loadMovies() async {
    final loadedMovies = await _dbService.getMovies();
    setState(() {
      movies = loadedMovies;
    });
  }

  Future<void> _saveMovie() async {
    if (_titleController.text.isEmpty ||
        _yearController.text.isEmpty ||
        _genreController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Заполните все поля!')),
      );
      return;
    }

    final movie = Movie(
      id: editingMovieId ?? DateTime.now().millisecondsSinceEpoch,
      title: _titleController.text,
      year: int.parse(_yearController.text),
      genre: _genreController.text,
      imagePath: _selectedImagePath,
    );

    if (editingMovieId != null) {
      await _dbService.updateMovie(movie);
    } else {
      await _dbService.addMovie(movie);
    }

    _clearForm();
    await _loadMovies();
  }

  void _clearForm() {
    _titleController.clear();
    _yearController.clear();
    _genreController.clear();
    setState(() {
      editingMovieId = null;
      _selectedImagePath = null;
    });
  }

  void _editMovie(Movie movie) {
    setState(() {
      editingMovieId = movie.id;
      _titleController.text = movie.title;
      _yearController.text = movie.year.toString();
      _genreController.text = movie.genre;
      _selectedImagePath = movie.imagePath;
    });
  }

  Future<void> _deleteMovie(int id) async {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Удаление фильма'),
          content: Text('Вы уверены, что хотите удалить этот фильм?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Отмена'),
            ),
            TextButton(
              onPressed: () async {
                await _dbService.deleteMovie(id);
                await _loadMovies();
                Navigator.pop(context);
              },
              child: Text('Удалить', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Мои фильмы'),
        backgroundColor: Colors.blue,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    TextField(
                      controller: _titleController,
                      decoration: InputDecoration(
                        labelText: 'Название фильма',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _yearController,
                            decoration: InputDecoration(
                              labelText: 'Год',
                              border: OutlineInputBorder(),
                            ),
                            keyboardType: TextInputType.number,
                          ),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _genreController,
                            decoration: InputDecoration(
                              labelText: 'Жанр',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10),

                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _pickImage,
                            icon: Icon(Icons.image),
                            label: Text('Выбрать постер'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.grey[200],
                              foregroundColor: Colors.black,
                            ),
                          ),
                        ),
                        if (_selectedImagePath != null) ...[
                          SizedBox(width: 10),
                          CircleAvatar(
                            backgroundImage: FileImage(File(_selectedImagePath!)),
                            radius: 20,
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        ElevatedButton(
                          onPressed: _saveMovie,
                          child: Text(editingMovieId != null ? 'Обновить' : 'Добавить'),
                        ),
                        if (editingMovieId != null)
                          TextButton(
                            onPressed: _clearForm,
                            child: Text('Отмена'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: ListView.builder(
              itemCount: movies.length,
              itemBuilder: (context, index) {
                final movie = movies[index];
                return Card(
                  margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  child: ListTile(
                    leading: movie.imagePath != null
                        ? CircleAvatar(
                            backgroundImage: FileImage(File(movie.imagePath!)),
                          )
                        : CircleAvatar(
                            child: Icon(Icons.movie),
                          ),
                    title: Text(movie.title),
                    subtitle: Text('${movie.year} • ${movie.genre}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: Icon(Icons.edit, color: Colors.blue),
                          onPressed: () => _editMovie(movie),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteMovie(movie.id),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
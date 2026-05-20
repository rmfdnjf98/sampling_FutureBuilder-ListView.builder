import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: ListSamplePage());
  }
}

class ListSamplePage extends StatefulWidget {
  const ListSamplePage({super.key});
  @override
  State<ListSamplePage> createState() => _ListSamplePageState();
}

class _ListSamplePageState extends State<ListSamplePage> {
  final Dio _dio = Dio();

  // late Future = 나중에 값이 채워질 Future 변수
  late Future<List<dynamic>> _future;

  @override
  void initState() {
    super.initState();
    // 화면이 처음 만들어질 때 자동으로 API 호출 시작
    _future = fetchTodos();
  }

  // API 호출 함수 — List 형태로 반환
  Future<List<dynamic>> fetchTodos() async {
    final response = await _dio.get(
      'https://jsonplaceholder.typicode.com/todos',
    );
    // response.data가 List 형태이므로 그대로 반환
    return response.data as List<dynamic>;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('FutureBuilder + ListView 샘플링')),
      body: FutureBuilder<List<dynamic>>(
        future: _future, // 어떤 Future를 기다릴지
        builder: (context, snapshot) {
          // ① 로딩 중 — 데이터 아직 안 옴
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // ② 에러 발생
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, color: Colors.red, size: 48),
                  const SizedBox(height: 8),
                  Text('에러: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _future = fetchTodos(); // 재시도
                      });
                    },
                    child: const Text('다시 시도'),
                  ),
                ],
              ),
            );
          }

          // ③ 데이터 도착
          final todos = snapshot.data!;

          // 데이터가 비어있을 때
          if (todos.isEmpty) {
            return const Center(child: Text('목록이 없습니다'));
          }

          return ListView.builder(
            itemCount: todos.length,
            itemBuilder: (context, index) {
              final todo = todos[index];
              return ListTile(
                // 완료 여부에 따라 아이콘 색상 변경
                leading: Icon(
                  todo['completed'] == true
                      ? Icons.check_circle
                      : Icons.radio_button_unchecked,
                  color: todo['completed'] == true ? Colors.green : Colors.grey,
                ),
                title: Text(todo['title']),
                subtitle: Text('ID: ${todo['id']}'),
                // 탭하면 ID 출력
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('선택: ${todo['title']}')),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

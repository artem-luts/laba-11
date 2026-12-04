import 'dart:async';
import 'dart:math';

// ======================= МОДЕЛІ ДАНИХ =======================

class User {
  final int id;
  final String name;
  final String email;

  const User({required this.id, required this.name, required this.email});

  @override
  String toString() => 'User(id: $id, name: $name, email: $email)';
}

class Product {
  final int id;
  final String title;
  final double price;

  const Product({required this.id, required this.title, required this.price});

  @override
  String toString() =>
      '#$id $title — ${price.toStringAsFixed(2)} грн';
}

class Order {
  final int id;
  final List<int> productIds;
  final double total;
  final String status;

  const Order({
    required this.id,
    required this.productIds,
    required this.total,
    required this.status,
  });

  @override
  String toString() =>
      'Замовлення #$id | товари: $productIds | сума: ${total.toStringAsFixed(2)} грн | $status';
}

// ======================= ВЛАСНИЙ ВИНЯТОК =======================

class NetworkException implements Exception {
  final String message;
  const NetworkException(this.message);

  @override
  String toString() => 'NetworkException: $message';
}

// ======================= "СЕРВЕР" (ІМІТАЦІЯ) =======================

final _random = Random();

/// Імітує мережевий збій з заданою ймовірністю.
void _maybeFail(String operation, {double chance = 0.0}) {
  if (_random.nextDouble() < chance) {
    throw NetworkException('Не вдалося виконати "$operation"');
  }
}

/// Повертає інформацію про користувача (затримка 2 с).
Future<User> getUser() async {
  print('  [getUser] запит надіслано...');
  await Future.delayed(const Duration(seconds: 2));
  _maybeFail('getUser');
  print('  [getUser] відповідь отримано');
  return const User(id: 1, name: 'Олена Коваленко', email: 'olena@example.com');
}

/// Повертає список доступних товарів (затримка 3 с).
Future<List<Product>> getProducts() async {
  print('  [getProducts] запит надіслано...');
  await Future.delayed(const Duration(seconds: 3));
  _maybeFail('getProducts');
  print('  [getProducts] відповідь отримано');
  return const [
    Product(id: 101, title: 'Ноутбук', price: 32999.00),
    Product(id: 102, title: 'Миша бездротова', price: 599.50),
    Product(id: 103, title: 'Клавіатура', price: 1299.99),
    Product(id: 104, title: 'Монітор 27"', price: 8450.00),
  ];
}

/// Повертає історію замовлень користувача (затримка 1 с).
Future<List<Order>> getOrders() async {
  print('  [getOrders] запит надіслано...');
  await Future.delayed(const Duration(seconds: 1));
  _maybeFail('getOrders');
  print('  [getOrders] відповідь отримано');
  return const [
    Order(id: 5001, productIds: [101, 102], total: 33598.50, status: 'Доставлено'),
    Order(id: 5002, productIds: [103], total: 1299.99, status: 'В дорозі'),
  ];
}

/// Операція, яка завжди завершується помилкою (для демонстрації).
Future<String> getBrokenData() async {
  await Future.delayed(const Duration(milliseconds: 500));
  throw const NetworkException('Сервер недоступний (500)');
}

/// Операція, яка виконується занадто довго (для демонстрації timeout).
Future<String> getSlowData() async {
  await Future.delayed(const Duration(seconds: 10));
  return 'повільні дані';
}

// ======================= ДОПОМІЖНІ ФУНКЦІЇ =======================

/// Повторює операцію до [attempts] разів у разі помилки.
Future<T> retry<T>(
    Future<T> Function() action, {
      int attempts = 3,
      Duration delay = const Duration(milliseconds: 500),
    }) async {
  for (var i = 1; i <= attempts; i++) {
    try {
      return await action();
    } on NetworkException catch (e) {
      print('  Спроба $i/$attempts невдала: $e');
      if (i == attempts) rethrow;
      await Future.delayed(delay);
    }
  }
  throw StateError('Недосяжний код');
}

void printHeader(String text) {
  print('\n${'=' * 55}\n$text\n${'=' * 55}');
}

void printResults(User user, List<Product> products, List<Order> orders) {
  print('\nКористувач: $user');
  print('\nТовари (${products.length}):');
  for (final p in products) {
    print('  - $p');
  }
  print('\nЗамовлення (${orders.length}):');
  for (final o in orders) {
    print('  - $o');
  }
}

// ======================= СЦЕНАРІЇ =======================

/// 1. Послідовне виконання: кожен await чекає на попередній.
Future<void> runSequential() async {
  printHeader('1. ПОСЛІДОВНЕ ВИКОНАННЯ (async/await)');
  final sw = Stopwatch()..start();

  final user = await getUser();
  final products = await getProducts();
  final orders = await getOrders();

  sw.stop();
  printResults(user, products, orders);
  print('\nЧас: ${sw.elapsedMilliseconds / 1000} с (очікується ≈ 6 с)');
}

/// 2. Паралельне виконання через Future.wait.
Future<void> runParallel() async {
  printHeader('2. ПАРАЛЕЛЬНЕ ВИКОНАННЯ (Future.wait)');
  final sw = Stopwatch()..start();

  final results = await Future.wait([
    getUser(),
    getProducts(),
    getOrders(),
  ]);

  sw.stop();
  printResults(
    results[0] as User,
    results[1] as List<Product>,
    results[2] as List<Order>,
  );
  print('\nЧас: ${sw.elapsedMilliseconds / 1000} с (очікується ≈ 3 с)');
}

/// 3. Паралельне виконання з типобезпечним результатом (запускаємо
/// всі Future одразу, а потім чекаємо на кожен).
Future<void> runParallelTyped() async {
  printHeader('3. ПАРАЛЕЛЬНО БЕЗ ПРИВЕДЕННЯ ТИПІВ');
  final sw = Stopwatch()..start();

  final userFuture = getUser();
  final productsFuture = getProducts();
  final ordersFuture = getOrders();

  final user = await userFuture;
  final products = await productsFuture;
  final orders = await ordersFuture;

  sw.stop();
  printResults(user, products, orders);
  print('\nЧас: ${sw.elapsedMilliseconds / 1000} с');
}

/// 4. Обробка помилок: try/catch/finally та .catchError.
Future<void> runErrorHandling() async {
  printHeader('4. ОБРОБКА ПОМИЛОК');

  // try / on / catch / finally
  try {
    print('Запит до зламаного сервера...');
    await getBrokenData();
  } on NetworkException catch (e) {
    print('Перехоплено: $e');
  } catch (e) {
    print('Невідома помилка: $e');
  } finally {
    print('finally: виконується завжди');
  }

  // Стиль з then / catchError / whenComplete
  await getBrokenData()
      .then((_) => print('Успіх'))
      .catchError((Object e) => print('catchError: $e'))
      .whenComplete(() => print('whenComplete: завершено'));
}

/// 5. Таймаут.
Future<void> runTimeout() async {
  printHeader('5. ТАЙМАУТ (Future.timeout)');
  try {
    final data = await getSlowData().timeout(const Duration(seconds: 2));
    print('Отримано: $data');
  } on TimeoutException {
    print('Перевищено час очікування (2 с)');
  }
}

/// 6. Повторні спроби з ненадійним з'єднанням.
Future<void> runRetry() async {
  printHeader('6. ПОВТОРНІ СПРОБИ (retry)');
  var counter = 0;

  try {
    final result = await retry<String>(() async {
      counter++;
      await Future.delayed(const Duration(milliseconds: 300));
      if (counter < 3) {
        throw NetworkException('Збій з\'єднання (спроба $counter)');
      }
      return 'Дані отримано з $counter-ї спроби';
    });
    print('Результат: $result');
  } on NetworkException catch (e) {
    print('Усі спроби вичерпано: $e');
  }
}

/// 7. Future.wait з eagerError та частковими результатами.
Future<void> runPartialFailure() async {
  printHeader('7. ЧАСТКОВІ ПОМИЛКИ ПРИ ПАРАЛЕЛЬНОМУ ВИКОНАННІ');

  // Обгортаємо кожен запит, щоб збій одного не ламав решту.
  Future<T?> safe<T>(Future<T> f, String name) async {
    try {
      return await f;
    } catch (e) {
      print('  [$name] помилка: $e');
      return null;
    }
  }

  final user = await safe(getUser(), 'getUser');
  final broken = await safe(getBrokenData(), 'getBrokenData');
  final orders = await safe(getOrders(), 'getOrders');

  print('\nUser: $user');
  print('Broken: $broken');
  print('Orders: ${orders?.length ?? 0} шт.');
}

/// 8. Stream: поступове надходження товарів.
Stream<Product> productStream() async* {
  const items = [
    Product(id: 201, title: 'Навушники', price: 1499.00),
    Product(id: 202, title: 'Вебкамера', price: 1899.00),
    Product(id: 203, title: 'Колонка', price: 2399.00),
  ];
  for (final item in items) {
    await Future.delayed(const Duration(milliseconds: 700));
    yield item;
  }
}

Future<void> runStream() async {
  printHeader('8. STREAM (async* / await for)');
  var total = 0.0;
  await for (final product in productStream()) {
    print('  Новий товар: $product');
    total += product.price;
  }
  print('Загальна вартість: ${total.toStringAsFixed(2)} грн');
}

// ======================= ТОЧКА ВХОДУ =======================

Future<void> main() async {
  print('ЛР №11. Основи асинхронного програмування (Dart)');

  await runSequential();
  await runParallel();
  await runParallelTyped();
  await runErrorHandling();
  await runTimeout();
  await runRetry();
  await runPartialFailure();
  await runStream();

  printHeader('Роботу завершено');
}
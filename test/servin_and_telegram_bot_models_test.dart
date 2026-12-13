import 'package:flutter_test/flutter_test.dart';
import 'package:service_manager_front/src/domain/models/receipts.dart';
import 'package:service_manager_front/src/domain/models/servins.dart';
import 'package:service_manager_front/src/domain/models/telegram_bots.dart';
import 'package:service_manager_front/src/modules/servin/view/servin_type_visuals.dart';

void main() {
  test('ServinInDb parses billingCycle and nextPayment', () {
    final nextPaymentMs = DateTime(2027, 12, 1).millisecondsSinceEpoch;
    final servin = ServinInDb.fromJson({
      'id': 's1',
      'apiKey': 'key',
      'name': 'Cliente Anual',
      'nickname': 'anual',
      'ownerName': 'Owner',
      'type': 'neptuno',
      'url': 'https://example.com',
      'isActive': true,
      'price': 5000,
      'billingCycle': 'annual',
      'nextPayment': nextPaymentMs,
      'createdAt': 1700000000000,
    });

    expect(servin.billingCycle, ServinBillingCycle.annual);
    expect(servin.nextPayment?.millisecondsSinceEpoch, nextPaymentMs);
    expect(servin.toJson()['billingCycle'], 'annual');
    expect(servin.toJson()['nextPayment'], nextPaymentMs);
  });

  test('ServinBillingStatus and SyncNextPaymentResult parse new fields', () {
    final nextPaymentMs = DateTime(2027, 1, 15).millisecondsSinceEpoch;
    final status = ServinBillingStatus.fromJson({
      'servinId': 's1',
      'servinName': 'Cliente',
      'servinNickname': 'cli',
      'ownerName': 'Owner',
      'type': 'neptuno',
      'isDemo': false,
      'isActive': true,
      'price': 500,
      'billingCycle': 'annual',
      'nextPayment': nextPaymentMs,
      'isPendingPayment': false,
    });

    expect(status.billingCycle, 'annual');
    expect(status.nextPayment?.millisecondsSinceEpoch, nextPaymentMs);

    final sync = SyncNextPaymentResult.fromJson({'updatedCount': 4, 'totalServins': 10});
    expect(sync.updatedCount, 4);
    expect(sync.totalServins, 10);
  });

  test('TelegramBotInDb and UpdateTelegramBot serialize cleanly', () {
    final bot = TelegramBotInDb.fromJson({
      'id': 'b1',
      'name': 'Alertas',
      'token': '123456:TOKEN',
      'chatId': '-100123',
      'description': 'Notificaciones',
      'isActive': true,
      'createdAt': 1700000000000,
    });

    expect(bot.id, 'b1');
    expect(bot.name, 'Alertas');
    expect(bot.chatId, '-100123');
    expect(bot.isActive, isTrue);

    final update = UpdateTelegramBot(name: 'Nuevo Nombre', isActive: false);
    expect(update.toJson(), {'name': 'Nuevo Nombre', 'isActive': false});

    final inspect = TelegramBotInspectResult.fromJson({
      'ok': true,
      'botUsername': 'mi_bot',
      'botName': 'Mi Bot',
      'chats': [
        {
          'chatId': '-10012345',
          'title': 'Grupo Pagos',
          'type': 'supergroup',
          'username': null,
        },
      ],
      'warning': null,
    });
    expect(inspect.ok, isTrue);
    expect(inspect.botUsername, 'mi_bot');
    expect(inspect.chats.length, 1);
    expect(inspect.chats.first.chatId, '-10012345');
  });

  test('formatDaysUntilPayment formats future, today and overdue dates', () {
    final now = DateTime(2026, 12, 4, 15, 30);
    expect(formatDaysUntilPayment(DateTime(2026, 12, 10), now: now), 'Faltan 6 días');
    expect(formatDaysUntilPayment(DateTime(2026, 12, 5), now: now), 'Falta 1 día');
    expect(formatDaysUntilPayment(DateTime(2026, 12, 4), now: now), 'Vence hoy');
    expect(formatDaysUntilPayment(DateTime(2026, 12, 3), now: now), 'Vencido hace 1 día');
    expect(formatDaysUntilPayment(DateTime(2026, 12, 1), now: now), 'Vencido hace 3 días');
  });

  test('ServinInDb parses and serializes cometabox type', () {
    final servin = ServinInDb.fromJson({
      'id': 's-cb-1',
      'apiKey': 'key-cb',
      'name': 'Clínica Cometa',
      'nickname': 'clinica-cometa',
      'ownerName': 'Dr. House',
      'type': 'cometabox',
      'url': 'https://cometabox.example.com',
      'isActive': true,
      'price': 1500,
      'createdAt': 1700000000000,
    });

    expect(servin.type, ServinType.cometabox);
    expect(servin.toJson()['type'], 'cometabox');
  });

  test('ServinType displayName returns the TOTP issuer label', () {
    expect(ServinType.neptuno.displayName, 'Neptuno');
    expect(ServinType.mercury.displayName, 'Mercury');
    expect(ServinType.serum.displayName, 'Serum');
    expect(ServinType.cometabox.displayName, 'Cometabox');
  });
}

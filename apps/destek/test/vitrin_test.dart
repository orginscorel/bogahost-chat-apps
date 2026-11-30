import 'package:destek/veri/vitrin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('demo istemci: yanıt mesaj olarak döner ve yoklamada görünür', () async {
    final api = VitrinApi();
    final r = await api.post('/api/app/v1/chats/1/reply', {'body': 'Merhaba, yardımcı olayım.', 'internal': 0}) as Map;
    final m = r['message'] as Map;
    expect(m['body'], 'Merhaba, yardımcı olayım.');
    expect(m['own'], true);
    expect(m['id'], greaterThan(109));
    final p = await api.get('/api/app/v1/chats/1/poll', q: {'after': 109}) as Map;
    expect((p['messages'] as List).map((x) => (x as Map)['id']), contains(m['id']));
  });

  test('demo istemci: ekranların beklediği anahtarlar dolu', () async {
    final api = VitrinApi();
    expect(((await api.get('/api/app/v1/dashboard')) as Map)['stats'], isA<Map>());
    expect(((await api.get('/api/app/v1/chats/1/visitor')) as Map)['visitor'], isA<Map>());
    expect(((await api.get('/api/app/v1/visitors/1')) as Map)['session'], isA<Map>());
    expect(((await api.post('/api/app/v1/chats/1/ai/suggest')) as Map)['text'], isA<String>());
    expect(((await api.get('/api/app/v1/agents')) as Map)['agents'], isNotEmpty);
    expect(((await api.get('/api/app/v1/canned')) as Map)['items'], isNotEmpty);
    await api.post('/api/app/v1/chats/1/close');
    final c = await api.get('/api/app/v1/chats', q: {'status': 'closed'}) as Map;
    expect((c['conversations'] as List).map((x) => (x as Map)['id']), contains(1));
  });
}

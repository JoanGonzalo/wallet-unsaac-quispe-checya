"""Verifica firestore.rules contra el Firebase Local Emulator Suite.

Uso (con `firebase emulators:start --only auth,firestore` en marcha):

    python tool/verify_firestore_rules.py

Crea dos usuarios desechables (A y B) en el emulador de Auth, obtiene sus
ID tokens y ejecuta cada caso de la matriz de acceso con la API REST de
Firestore. El emulador evalúa las reglas reales con esos tokens. Solo
funciona contra localhost: no toca ningún proyecto real ni guarda claves.
"""

import json
import secrets
import sys
import urllib.error
import urllib.request

PROJECT = 'demo-wallet-unsaac'
AUTH = 'http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1'
DOCS = (f'http://127.0.0.1:8080/v1/projects/{PROJECT}'
        '/databases/(default)/documents')


def call(method, url, body=None, token=None):
    data = None if body is None else json.dumps(body).encode()
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header('Content-Type', 'application/json')
    if token:
        req.add_header('Authorization', f'Bearer {token}')
    try:
        with urllib.request.urlopen(req) as res:
            raw = res.read()
            return res.status, json.loads(raw) if raw else {}
    except urllib.error.HTTPError as err:
        raw = err.read()
        return err.code, json.loads(raw) if raw else {}


def sign_up(label):
    email = f'reglas-{label}-{secrets.token_hex(3)}@unsaac.edu.pe'
    status, body = call('POST', f'{AUTH}/accounts:signUp?key=fake-api-key',
                        {'email': email, 'password': secrets.token_urlsafe(12),
                         'returnSecureToken': True})
    assert status == 200, body
    return body['localId'], body['idToken'], email


def app_users():
    status, body = call(
        'POST',
        f'{AUTH}/projects/{PROJECT}/accounts:query', {}, token='owner')
    if status != 200:
        return []
    return [(u['localId'], u.get('email', '')) for u in body.get('userInfo', [])
            if not u.get('email', '').startswith('reglas-')]


def fields(title='Pasaje', amount=3.5, type_='expense',
           date='2026-11-06T12:00:00Z', **extra):
    f = {
        'title': {'stringValue': title},
        'category': {'stringValue': 'Transporte'},
        'amount': {'doubleValue': amount},
        'type': {'stringValue': type_},
        'date': {'timestampValue': date},
    }
    f.update(extra)
    return {'fields': f}


def month_query(uid, token, start, end):
    """Reto 1 (S5): where('date', >= start), where('date', < end), orderBy desc."""
    body = {'structuredQuery': {
        'from': [{'collectionId': 'transactions'}],
        'where': {'compositeFilter': {'op': 'AND', 'filters': [
            {'fieldFilter': {'field': {'fieldPath': 'date'},
                             'op': 'GREATER_THAN_OR_EQUAL',
                             'value': {'timestampValue': start}}},
            {'fieldFilter': {'field': {'fieldPath': 'date'},
                             'op': 'LESS_THAN',
                             'value': {'timestampValue': end}}},
        ]}},
        'orderBy': [{'field': {'fieldPath': 'date'}, 'direction': 'DESCENDING'}],
    }}
    status, res = call('POST', f'{DOCS}/users/{uid}:runQuery', body, token)
    if 200 <= status < 300 and isinstance(res, list):
        ids = [r['document']['name'].rsplit('/', 1)[-1]
               for r in res if 'document' in r]
        return status, ids
    return status, res


def tx(uid, doc=None):
    base = f'{DOCS}/users/{uid}/transactions'
    return base if doc is None else f'{base}/{doc}'


def main():
    uid_a, tok_a, mail_a = sign_up('a')
    uid_b, tok_b, mail_b = sign_up('b')
    others = app_users()
    print(f'Usuario A: {mail_a}  uid={uid_a}')
    print(f'Usuario B: {mail_b}  uid={uid_b}')
    for uid, mail in others:
        print(f'Usuario de la app: {mail}  uid={uid}')
    print()

    cases = [
        ('A crea un movimiento válido en su ruta', True,
         lambda: call('POST', tx(uid_a) + '?documentId=tx-a1', fields(), tok_a)),
        ('A lee su propia colección', True,
         lambda: call('GET', tx(uid_a), token=tok_a)),
        ('B lee la colección de A', False,
         lambda: call('GET', tx(uid_a), token=tok_b)),
        ('B lee un documento de A', False,
         lambda: call('GET', tx(uid_a, 'tx-a1'), token=tok_b)),
        ('B escribe en la ruta de A', False,
         lambda: call('POST', tx(uid_a) + '?documentId=tx-b1', fields(), tok_b)),
        ('B elimina un movimiento de A', False,
         lambda: call('DELETE', tx(uid_a, 'tx-a1'), token=tok_b)),
        ('Sin sesión lee la colección de A', False,
         lambda: call('GET', tx(uid_a))),
        ('A crea con monto 0', False,
         lambda: call('POST', tx(uid_a) + '?documentId=tx-a2',
                      fields(amount=0), tok_a)),
        ('A crea con un campo extra', False,
         lambda: call('POST', tx(uid_a) + '?documentId=tx-a3',
                      fields(admin={'booleanValue': True}), tok_a)),
        ('A crea con tipo inválido', False,
         lambda: call('POST', tx(uid_a) + '?documentId=tx-a4',
                      fields(type_='regalo'), tok_a)),
        ('A crea con título vacío', False,
         lambda: call('POST', tx(uid_a) + '?documentId=tx-a5',
                      fields(title=''), tok_a)),
        ('A consulta noviembre (rango + orden desc)', True,
         lambda: month_query(uid_a, tok_a, '2026-11-01T05:00:00Z',
                             '2026-12-01T05:00:00Z')),
        ('B consulta noviembre en la ruta de A', False,
         lambda: month_query(uid_a, tok_b, '2026-11-01T05:00:00Z',
                             '2026-12-01T05:00:00Z')),
        ('A actualiza su movimiento', True,
         lambda: call('PATCH', tx(uid_a, 'tx-a1'), fields(amount=4.0), tok_a)),
    ]
    for uid, mail in others:
        cases.append((f'B lee la colección de {mail}', False,
                      lambda uid=uid: call('GET', tx(uid), token=tok_b)))
    # Reto 2 (S5): borrado lógico.
    cases += [
        ('A crea con deletedAt nulo explícito', True,
         lambda: call('POST', tx(uid_a) + '?documentId=tx-a6',
                      fields(deletedAt={'nullValue': None}), tok_a)),
        ('A envía su movimiento a la papelera (deletedAt)', True,
         lambda: call('PATCH', tx(uid_a, 'tx-a6')
                      + '?updateMask.fieldPaths=deletedAt',
                      {'fields': {'deletedAt': {
                          'timestampValue': '2026-12-06T15:00:00Z'}}}, tok_a)),
        ('A crea un movimiento ya borrado', False,
         lambda: call('POST', tx(uid_a) + '?documentId=tx-a7',
                      fields(deletedAt={
                          'timestampValue': '2026-12-06T15:00:00Z'}), tok_a)),
        ('A marca deletedAt con un string', False,
         lambda: call('PATCH', tx(uid_a, 'tx-a6')
                      + '?updateMask.fieldPaths=deletedAt',
                      {'fields': {'deletedAt': {'stringValue': 'ayer'}}}, tok_a)),
        ('B envía a la papelera un movimiento de A', False,
         lambda: call('PATCH', tx(uid_a, 'tx-a6')
                      + '?updateMask.fieldPaths=deletedAt',
                      {'fields': {'deletedAt': {
                          'timestampValue': '2026-12-06T15:00:00Z'}}}, tok_b)),
    ]
    cases.append(('A elimina su movimiento', True,
                  lambda: call('DELETE', tx(uid_a, 'tx-a1'), token=tok_a)))

    width = max(len(c[0]) for c in cases) + 2
    print(f'{"Caso":<{width}}{"Esperado":<12}{"Obtenido":<22}Resultado')
    print('-' * (width + 46))
    failures = 0
    for name, allowed, run in cases:
        status, body = run()
        ok_status = 200 <= status < 300
        got = 'Permitido' if ok_status else (
            'Denegado' if status == 403 else f'Error {status}')
        if status == 403:
            got += ' (403)'
        good = ok_status == allowed
        failures += 0 if good else 1
        expected = 'Permitido' if allowed else 'Denegado'
        print(f'{name:<{width}}{expected:<12}{got:<22}{"OK" if good else "FALLA"}')
    print()
    print(f'{len(cases) - failures}/{len(cases)} casos coinciden con la matriz.')
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main())

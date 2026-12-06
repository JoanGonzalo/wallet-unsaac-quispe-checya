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
    return f


def doc_name(uid, doc):
    return (f'projects/{PROJECT}/databases/(default)/documents'
            f'/users/{uid}/transactions/{doc}')


def commit(write, token):
    return call('POST', f'{DOCS}:commit', {'writes': [write]}, token)


def server_time(*paths):
    return [{'fieldPath': p, 'setToServerValue': 'REQUEST_TIME'} for p in paths]


def create(uid, doc, token, created_by, audit=True, **overrides):
    """Alta como la hace la app: contenido + createdBy + fechas del servidor
    (Reto 3). `overrides` cambia campos para probar datos inválidos."""
    f = fields(**{k: v for k, v in overrides.items()
                  if k in ('title', 'amount', 'type_', 'date')})
    f.update({k: v for k, v in overrides.items()
              if k not in ('title', 'amount', 'type_', 'date')})
    write = {'update': {'name': doc_name(uid, doc), 'fields': f},
             'currentDocument': {'exists': False}}
    if audit:
        f.setdefault('createdBy', {'stringValue': created_by})
        transforms = [p for p in ('createdAt', 'updatedAt') if p not in f]
        if transforms:
            write['updateTransforms'] = server_time(*transforms)
    return commit(write, token)


def update(uid, doc, token, values, stamp=True):
    """Edición parcial (updateMask) con updatedAt del servidor (Reto 3)."""
    write = {'update': {'name': doc_name(uid, doc), 'fields': values},
             'updateMask': {'fieldPaths': list(values)},
             'currentDocument': {'exists': True}}
    if stamp:
        write['updateTransforms'] = server_time('updatedAt')
    return commit(write, token)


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
    return call('POST', f'{DOCS}/users/{uid}:runQuery', body, token)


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

    ts = {'timestampValue': '2026-12-06T15:00:00Z'}
    nov = ('2026-11-01T05:00:00Z', '2026-12-01T05:00:00Z')
    cases = [
        # Sesión 5: aislamiento por uid y validación.
        ('A crea un movimiento válido en su ruta', True,
         lambda: create(uid_a, 'tx-a1', tok_a, uid_a)),
        ('A lee su propia colección', True,
         lambda: call('GET', tx(uid_a), token=tok_a)),
        ('B lee la colección de A', False,
         lambda: call('GET', tx(uid_a), token=tok_b)),
        ('B lee un documento de A', False,
         lambda: call('GET', tx(uid_a, 'tx-a1'), token=tok_b)),
        ('B escribe en la ruta de A', False,
         lambda: create(uid_a, 'tx-b1', tok_b, uid_b)),
        ('B elimina un movimiento de A', False,
         lambda: call('DELETE', tx(uid_a, 'tx-a1'), token=tok_b)),
        ('Sin sesión lee la colección de A', False,
         lambda: call('GET', tx(uid_a))),
        ('A crea con monto 0', False,
         lambda: create(uid_a, 'tx-a2', tok_a, uid_a, amount=0)),
        ('A crea con un campo extra', False,
         lambda: create(uid_a, 'tx-a3', tok_a, uid_a,
                        admin={'booleanValue': True})),
        ('A crea con tipo inválido', False,
         lambda: create(uid_a, 'tx-a4', tok_a, uid_a, type_='regalo')),
        ('A crea con título vacío', False,
         lambda: create(uid_a, 'tx-a5', tok_a, uid_a, title='')),
        ('A actualiza su movimiento', True,
         lambda: update(uid_a, 'tx-a1', tok_a, {'amount': {'doubleValue': 4.0}})),
        # Reto 1: consulta por rango.
        ('A consulta noviembre (rango + orden desc)', True,
         lambda: month_query(uid_a, tok_a, *nov)),
        ('B consulta noviembre en la ruta de A', False,
         lambda: month_query(uid_a, tok_b, *nov)),
        # Reto 2: borrado lógico.
        ('A crea con deletedAt nulo explícito', True,
         lambda: create(uid_a, 'tx-a6', tok_a, uid_a,
                        deletedAt={'nullValue': None})),
        ('A envía su movimiento a la papelera', True,
         lambda: update(uid_a, 'tx-a6', tok_a, {'deletedAt': ts})),
        ('A crea un movimiento ya borrado', False,
         lambda: create(uid_a, 'tx-a7', tok_a, uid_a, deletedAt=ts)),
        ('A marca deletedAt con un string', False,
         lambda: update(uid_a, 'tx-a6', tok_a,
                        {'deletedAt': {'stringValue': 'ayer'}})),
        ('B envía a la papelera un movimiento de A', False,
         lambda: update(uid_a, 'tx-a6', tok_b, {'deletedAt': ts})),
        # S6 Reto 3: restaurar desde la papelera.
        ('B restaura un movimiento de A', False,
         lambda: update(uid_a, 'tx-a6', tok_b,
                        {'deletedAt': {'nullValue': None}})),
        ('A restaura sin actualizar updatedAt', False,
         lambda: update(uid_a, 'tx-a6', tok_a,
                        {'deletedAt': {'nullValue': None}}, stamp=False)),
        ('A restaura su movimiento (deletedAt = null)', True,
         lambda: update(uid_a, 'tx-a6', tok_a,
                        {'deletedAt': {'nullValue': None}})),
        # Reto 3: auditoría.
        ('A crea sin campos de auditoría', False,
         lambda: create(uid_a, 'tx-a8', tok_a, uid_a, audit=False)),
        ('A crea firmando como B (createdBy falso)', False,
         lambda: create(uid_a, 'tx-a9', tok_a, uid_b)),
        ('A crea con createdAt elegido por el cliente', False,
         lambda: create(uid_a, 'tx-a10', tok_a, uid_a, createdAt=ts)),
        ('A edita y cambia createdAt', False,
         lambda: update(uid_a, 'tx-a1', tok_a, {'createdAt': ts})),
        ('A edita y cambia createdBy', False,
         lambda: update(uid_a, 'tx-a1', tok_a,
                        {'createdBy': {'stringValue': uid_b}})),
        ('A edita sin actualizar updatedAt', False,
         lambda: update(uid_a, 'tx-a1', tok_a,
                        {'title': {'stringValue': 'Pasaje UNSAAC'}},
                        stamp=False)),
        ('A edita conservando la auditoría', True,
         lambda: update(uid_a, 'tx-a1', tok_a,
                        {'title': {'stringValue': 'Pasaje UNSAAC'}})),
    ]
    for uid, mail in others:
        cases.append((f'B lee la colección de {mail}', False,
                      lambda uid=uid: call('GET', tx(uid), token=tok_b)))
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

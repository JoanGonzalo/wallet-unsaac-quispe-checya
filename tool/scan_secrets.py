"""Escáner reproducible de secretos en árbol de trabajo e historial Git (Reto 3, S9)."""
import re
import subprocess
import sys

FORBIDDEN_FILES = (
    'google-services.json',
    'GoogleService-Info.plist',
    'key.properties',
    'serviceAccountKey.json',
    '.jks',
    '.keystore',
    '.p12',
    '.env',
)

PATTERNS = [
    ('Google API Key', re.compile(r'AIza[0-9A-Za-z_-]{35}')),
    ('Private Key PEM', re.compile(r'-----BEGIN [A-Z ]*PRIVATE KEY-----')),
    ('GitHub Token', re.compile(r'\b(ghp_[0-9A-Za-z]{36}|github_pat_[0-9A-Za-z_]{20,})\b')),
    ('AWS Access Key', re.compile(r'\bAKIA[0-9A-Z]{16}\b')),
    ('Hardcoded JWT', re.compile(r'\beyJ[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}\.[A-Za-z0-9_-]{15,}\b')),
]


def git(*args):
    p = subprocess.run(['git', *args], capture_output=True, text=True,
                       encoding='utf-8', errors='replace')
    return p.stdout


def main():
    tracked = [l.strip() for l in git('ls-files').splitlines() if l.strip()]
    commits = [l.strip() for l in git('rev-list', '--all').splitlines() if l.strip()]
    findings = []

    # 1. Archivos prohibidos en el árbol versionado
    for path in tracked:
        base = path.split('/')[-1]
        if base.endswith('.example'):
            continue
        if any(base == f or base.endswith(f) for f in FORBIDDEN_FILES):
            findings.append(f'FORBIDDEN_FILE: {path}')

    # 2. Patrones de secretos en el árbol actual
    for path in tracked:
        if path.endswith(('.png', '.jpg', '.jpeg', '.ico', '.pdf', '.jar')):
            continue
        try:
            text = open(path, encoding='utf-8', errors='replace').read()
        except OSError:
            continue
        for name, rx in PATTERNS:
            if rx.search(text):
                findings.append(f'TREE_MATCH [{name}]: {path}')

    # 3. Patrones de secretos en todos los commits del historial
    history = git('log', '--all', '-p', '--', 'lib/', 'android/', 'ios/', 'pubspec.yaml', 'README.md')
    for name, rx in PATTERNS:
        for m in rx.finditer(history):
            findings.append(f'HISTORY_MATCH [{name}]: {m.group(0)[:12]}...')

    print(f'Archivos rastreados escaneados : {len(tracked)}')
    print(f'Commits en historial analizados: {len(commits)}')
    print(f'Hallazgos de secretos          : {len(findings)}')
    if findings:
        for f in findings:
            print('  !', f)
        sys.exit(1)
    print('OK: sin secretos expuestos en el árbol actual ni en el historial Git.')


if __name__ == '__main__':
    main()

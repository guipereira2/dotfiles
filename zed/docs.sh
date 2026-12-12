#!/usr/bin/env bash
# Abre docs de Python (pydoc) ou Go (go doc) como Markdown no Zed.
# Pergunta o que buscar; Enter vazio sai.
# A linguagem vem da raiz do projeto; "py nome" ou "go nome" força uma delas.

# /tmp: descartável. O read_only_files do settings.json usa este caminho.
out=/tmp/zed-docs

if [ -x .venv/bin/python ]; then
    python=.venv/bin/python
else
    python=python3
fi

langs=(py go)
if [ -f go.mod ] && [ ! -d .venv ] && [ ! -f pyproject.toml ] &&
    [ ! -f requirements.txt ] && [ ! -f setup.py ]; then
    langs=(go)
fi

consultar() {
    case $1 in
        py) "$python" -m pydoc "$2" ;;
        go) go doc -all "$2" ;;
    esac </dev/null 2>&1
}

abrir() {
    local name=$1 lang doc file
    shift
    for lang in "$@"; do
        if doc=$(consultar "$lang" "$name"); then
            file="$out/$lang/${name//\//_}.md"
            mkdir -p "$out/$lang"
            rm -f "$file"
            printf '%s\n' "$doc" > "$file"
            chmod 444 "$file"
            # sem --add, para não entrar no project panel
            zed --existing "$file"
            return
        fi
        printf '[%s] %s\n' "$lang" "$(grep -v '^Use help' <<< "$doc")"
    done
    return 1
}

while read -erp "docs> " first second; do
    [ -z "$first" ] && exit 0
    name=$first
    busca=("${langs[@]}")
    if [ -n "$second" ] && [[ $first == py || $first == go ]]; then
        name=$second
        busca=("$first")
    fi
    # evita que "-b" e afins virem opções do pydoc ou do go doc
    [[ $name == -* ]] && { echo "nome inválido: $name"; continue; }
    abrir "$name" "${busca[@]}" && exit 0
done
exit 0

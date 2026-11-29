# Estrela Michelin Regional — API (UC-C04)

API em Ruby on Rails do caso de uso **UC-C04 Buscar restaurantes por contexto**:
o cliente informa cidade, ocasião, vibe, culinária, preço, nota mínima e
comodidades, e recebe os restaurantes ordenados pela compatibilidade com o que pediu.

O front (React) fica no repositório `estrela-michelim-regional-web` e chama esta API.

## Como rodar

Pré-requisitos: Ruby 3.4 (veja `.ruby-version`) e Bundler. O banco é SQLite (só um arquivo, nada para instalar).

```bash
bundle install
bin/rails db:setup      # cria o banco, as tabelas e carrega o seed
bin/rails server        # API em http://localhost:3000
```

Para recomeçar o banco do zero: `bin/rails db:reset`.

## Endpoints

### `GET /api/v1/search_options`

Opções para montar os filtros.

```json
{
  "cities":    [{ "id": 1, "name": "Maringá", "state": "PR" }],
  "cuisines":  [{ "id": 1, "name": "Italiana" }],
  "occasions": [{ "id": 8, "name": "Jantar romântico" }],
  "vibes":     [{ "id": 13, "name": "Aconchegante" }],
  "amenities": [{ "id": 18, "name": "Estacionamento" }],
  "tags": { "cuisine": [...], "occasion": [...], "vibe": [...], "amenity": [...] },
  "price_ranges": [1, 2, 3, 4],
  "min_ratings": [3.0, 3.5, 4.0, 4.5]
}
```

### `GET /api/v1/restaurants/search`

Todos os parâmetros são opcionais (RN-C01):

| Parâmetro | Exemplo | Efeito |
|---|---|---|
| `city_id` | `1` | Filtra pela cidade |
| `min_rating` | `4.0` | Filtra pela nota mínima |
| `amenities[]` | `18` | Filtra: o restaurante precisa ter **todas** |
| `occasions[]` | `8` | Pontua (peso 30) |
| `vibes[]` | `13` | Pontua (peso 30) |
| `cuisines[]` | `1` | Pontua (peso 25) |
| `price_range` | `2` | Pontua (peso 15; faixa vizinha vale metade) |

Cabeçalho opcional `X-Client-Id`: identifica o cliente e grava a busca no histórico (RN-C09).

```json
{
  "ordering": "compatibility",
  "results": [
    {
      "id": 1, "name": "Cantina da Nonna", "city": "Maringá", "neighborhood": "Zona 7",
      "price_range": 2, "average_rating": 4.6,
      "compatibility": 100,
      "matched_tags": ["Italiana", "Jantar romântico", "Aconchegante"],
      "is_new": true
    }
  ],
  "suggestion": null
}
```

- `ordering` é `"rating"` e `compatibility` é `null` quando não há ocasião nem vibe (fluxo 1a).
- `suggestion` aparece quando não há resultado (fluxo 5c): `{ "remove": "amenities", "would_return": 2 }`.
- Parâmetro inválido devolve **422**: `{ "error": "invalid_params", "fields": ["city_id"] }`.

## Regras implementadas

| Regra | O que faz | Onde está |
|---|---|---|
| RN-E05 | Só aprovados, com faixa de preço, vibe e ocasião | `Restaurant.eligible` (`app/models/restaurant.rb`) |
| RF23 | Aprovado há menos de 30 dias ganha o selo "Novidade" | `Restaurant#recently_approved?` |
| RN-C01 | Critério vazio é ignorado | `RestaurantSearch#normalize` (`app/services/restaurant_search.rb`) |
| RN-C02 | Compatibilidade ponderada, corte de 40% | `RestaurantSearch#compatibility` e `#results` |
| Fluxo 1a | Sem ocasião nem vibe, ordena pela nota | `RestaurantSearch#context?` e `#ordering` |
| Fluxo 5c | Sem resultado, sugere o critério a remover | `RestaurantSearch#suggestion` |
| RN-C09 | Histórico das 50 últimas buscas do cliente | `SearchHistory.record` (`app/models/search_history.rb`) |

## Roteiro de demonstração

Com o seed carregado, a busca da Maria (Maringá + Jantar romântico + Aconchegante + Italiana + `$$`) devolve:

| Restaurante | Compatibilidade |
|---|---|
| Cantina da Nonna (Novidade) | 100% |
| Casa Tulipa | 68% |
| Forneria 44 | 40% |

## Testes

```bash
bin/rails test      # todos os testes (models, service, endpoints, CORS e o roteiro)
bin/rubocop         # estilo do código
```

`test/integration/roteiro_demonstracao_test.rb` roda o seed de verdade e confere o roteiro acima.

## CORS

A API libera o front em `http://localhost:5173`. Para outra origem, use a variável
`CORS_ORIGINS` (separadas por vírgula): `CORS_ORIGINS=https://meu-front.com bin/rails server`.

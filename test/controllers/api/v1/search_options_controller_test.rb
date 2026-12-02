require "test_helper"

# Testa o endpoint de ponta a ponta: faz a requisição HTTP de verdade
# (rota → controller → banco de teste) e confere o JSON devolvido.
class Api::V1::SearchOptionsControllerTest < ActionDispatch::IntegrationTest
  test "devolve cidades em ordem alfabética" do
    get "/api/v1/search_options"

    assert_response :success
    cities = response.parsed_body["cities"]
    assert_equal [ "Curitiba", "Maringá" ], cities.pluck("name")
    assert_equal({ "id" => cities(:curitiba).id, "name" => "Curitiba", "state" => "PR" }, cities.first)
  end

  test "agrupa as tags pelas quatro categorias, com id e nome" do
    get "/api/v1/search_options"

    tags = response.parsed_body["tags"]
    assert_equal %w[cuisine occasion vibe amenity], tags.keys
    assert_equal [ { "id" => tags(:italiana).id, "name" => "Italiana" } ], tags["cuisine"]
    assert_equal [ { "id" => tags(:aconchegante).id, "name" => "Aconchegante" } ], tags["vibe"]
  end

  test "devolve uma lista por categoria na raiz, no formato que a tela de filtros lê" do
    get "/api/v1/search_options"

    body = response.parsed_body
    assert_equal [ { "id" => tags(:italiana).id, "name" => "Italiana" } ], body["cuisines"]
    assert_equal [ { "id" => tags(:romantico).id, "name" => "Jantar romântico" } ], body["occasions"]
    assert_equal [ { "id" => tags(:aconchegante).id, "name" => "Aconchegante" } ], body["vibes"]
    assert_equal [ { "id" => tags(:estacionamento).id, "name" => "Estacionamento" } ], body["amenities"]
  end

  test "categoria sem tags aparece como lista vazia" do
    tags(:aconchegante).destroy

    get "/api/v1/search_options"

    assert_equal [], response.parsed_body["tags"]["vibe"]
  end

  test "devolve as faixas de preço e as notas mínimas" do
    get "/api/v1/search_options"

    assert_equal [ 1, 2, 3, 4 ], response.parsed_body["price_ranges"]
    assert_equal [ 3.0, 3.5, 4.0, 4.5 ], response.parsed_body["min_ratings"]
  end
end

require "test_helper"

# Testa o endpoint da busca de ponta a ponta (HTTP → controller → service → banco).
class Api::V1::RestaurantsControllerTest < ActionDispatch::IntegrationTest
  test "devolve os resultados no formato que o front lê" do
    get "/api/v1/restaurants/search", params: { city_id: cities(:maringa).id }

    assert_response :success
    body = response.parsed_body
    assert_equal %w[ordering results suggestion], body.keys

    cantina = body["results"].find { |result| result["name"] == "Cantina da Nonna" }
    assert_equal %w[id name city neighborhood price_range average_rating compatibility matched_tags is_new],
                 cantina.keys
    assert_equal "Maringá", cantina["city"]
    assert_equal 4.6, cantina["average_rating"]
    assert cantina["is_new"]   # aprovada há 12 dias (RF23)
  end

  test "busca sem nenhum parâmetro funciona (RN-C01)" do
    get "/api/v1/restaurants/search"

    assert_response :success
    assert_not_empty response.parsed_body["results"]
  end

  test "com ocasião ou vibe devolve a compatibilidade e as tags que bateram" do
    get "/api/v1/restaurants/search",
        params: { vibes: [ tags(:aconchegante).id ], cuisines: [ tags(:italiana).id ] }

    body = response.parsed_body
    assert_equal "compatibility", body["ordering"]
    cantina = body["results"].first
    assert_equal 100, cantina["compatibility"]
    assert_equal [ "Italiana", "Aconchegante" ], cantina["matched_tags"]
  end

  test "sem ocasião nem vibe devolve ordering rating e compatibility null (fluxo 1a)" do
    get "/api/v1/restaurants/search", params: { cuisines: [ tags(:italiana).id ] }

    body = response.parsed_body
    assert_equal "rating", body["ordering"]
    assert_nil body["results"].first["compatibility"]
  end

  test "busca sem resultado devolve a sugestão de critério a remover (fluxo 5c)" do
    # Só a cantina passa na cidade, e ela não tem estacionamento.
    get "/api/v1/restaurants/search",
        params: { city_id: cities(:maringa).id, amenities: [ tags(:estacionamento).id ] }

    body = response.parsed_body
    assert_empty body["results"]
    assert_equal({ "remove" => "amenities", "would_return" => 1 }, body["suggestion"])
  end

  test "com X-Client-Id grava a busca no histórico (RN-C09)" do
    assert_difference "SearchHistory.count", 1 do
      get "/api/v1/restaurants/search", params: { city_id: cities(:maringa).id },
                                        headers: { "X-Client-Id" => "maria" }
    end

    assert_equal cities(:maringa).id, SearchHistory.last.criteria["city_id"]
  end

  test "sem X-Client-Id a busca funciona e não grava histórico" do
    assert_no_difference "SearchHistory.count" do
      get "/api/v1/restaurants/search", params: { city_id: cities(:maringa).id }
    end

    assert_response :success
  end

  test "busca inválida não grava histórico" do
    assert_no_difference "SearchHistory.count" do
      get "/api/v1/restaurants/search", params: { city_id: 999_999 }, headers: { "X-Client-Id" => "maria" }
    end
  end

  test "cidade inexistente devolve 422 com o campo" do
    get "/api/v1/restaurants/search", params: { city_id: 999_999 }

    assert_response :unprocessable_content
    assert_equal({ "error" => "invalid_params", "fields" => [ "city_id" ] }, response.parsed_body)
  end
end

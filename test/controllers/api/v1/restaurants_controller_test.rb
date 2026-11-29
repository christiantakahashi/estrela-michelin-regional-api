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

  test "cidade inexistente devolve 422 com o campo" do
    get "/api/v1/restaurants/search", params: { city_id: 999_999 }

    assert_response :unprocessable_content
    assert_equal({ "error" => "invalid_params", "fields" => [ "city_id" ] }, response.parsed_body)
  end
end

require "test_helper"

# O front (localhost:5173) precisa poder ler as respostas da API (localhost:3000).
class CorsTest < ActionDispatch::IntegrationTest
  test "libera a origem do front" do
    get "/api/v1/search_options", headers: { "Origin" => "http://localhost:5173" }

    assert_equal "http://localhost:5173", response.headers["Access-Control-Allow-Origin"]
  end

  test "não libera uma origem desconhecida" do
    get "/api/v1/search_options", headers: { "Origin" => "http://site-qualquer.com" }

    assert_nil response.headers["Access-Control-Allow-Origin"]
  end

  test "responde ao preflight do navegador com o cabeçalho X-Client-Id" do
    options "/api/v1/restaurants/search", headers: {
      "Origin" => "http://localhost:5173",
      "Access-Control-Request-Method" => "GET",
      "Access-Control-Request-Headers" => "X-Client-Id"
    }

    assert_equal "http://localhost:5173", response.headers["Access-Control-Allow-Origin"]
    assert_match(/x-client-id/i, response.headers["Access-Control-Allow-Headers"].to_s)
  end
end

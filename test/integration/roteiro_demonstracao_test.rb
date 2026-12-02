require "test_helper"

# O roteiro da apresentação, de ponta a ponta: carrega o db/seeds.rb de verdade
# e faz as mesmas buscas que vamos mostrar, conferindo os números.
class RoteiroDemonstracaoTest < ActionDispatch::IntegrationTest
  setup do
    capture_io { Rails.application.load_seed }   # capture_io esconde o "puts" do seed
    @maringa = City.find_by!(name: "Maringá")
  end

  def tag_id(name) = Tag.find_by!(name: name).id

  def search(**params)
    get "/api/v1/restaurants/search", params: params
    response.parsed_body
  end

  test "fluxo principal: a Maria vê Cantina 100%, Casa Tulipa 68% e Forneria 40%" do
    body = search(city_id: @maringa.id,
                  occasions: [ tag_id("Jantar romântico") ],
                  vibes: [ tag_id("Aconchegante") ],
                  cuisines: [ tag_id("Italiana") ],
                  price_range: 2)

    assert_equal "compatibility", body["ordering"]
    assert_equal [ [ "Cantina da Nonna", 100, true ], [ "Casa Tulipa", 68, false ], [ "Forneria 44", 40, false ] ],
                 body["results"].map { |r| [ r["name"], r["compatibility"], r["is_new"] ] }
  end

  test "RN-E05: os italianos com cadastro incompleto não aparecem" do
    names = search(cuisines: [ tag_id("Italiana") ])["results"].pluck("name")

    assert_includes names, "Cantina da Nonna"
    assert_not_includes names, "Cantina Provisória"   # sem faixa de preço
    assert_not_includes names, "Bistrô do Largo"      # sem vibe
  end

  test "fluxo 1a: só Italiana ordena pela nota, sem porcentagem" do
    body = search(city_id: @maringa.id, cuisines: [ tag_id("Italiana") ])

    assert_equal "rating", body["ordering"]
    assert_equal "Sushi Hanako", body["results"].first["name"]   # nota 4.7, a maior de Maringá
    assert body["results"].all? { |r| r["compatibility"].nil? }
  end

  test "fluxo 5c: sem resultado, sugere remover as comodidades" do
    body = search(city_id: @maringa.id, vibes: [ tag_id("Aconchegante") ],
                  amenities: [ tag_id("Wi-Fi"), tag_id("Estacionamento") ])

    assert_empty body["results"]
    assert_equal "amenities", body["suggestion"]["remove"]
    assert body["suggestion"]["would_return"].positive?
  end

  test "erro 422: cidade que não existe" do
    body = search(city_id: 999_999)

    assert_response :unprocessable_content
    assert_equal [ "city_id" ], body["fields"]
  end
end

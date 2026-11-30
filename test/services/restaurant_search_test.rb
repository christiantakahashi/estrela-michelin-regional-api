require "test_helper"

# Testes do service da busca, direto no Ruby (sem HTTP).
# Fixture que já existe e é elegível: cantina (Maringá, $$, nota 4.6,
# Italiana + Jantar romântico + Aconchegante).
class RestaurantSearchTest < ActiveSupport::TestCase
  # RN-C01 + RN-E05
  test "sem critérios devolve todos os elegíveis e nenhum fora da RN-E05" do
    names = RestaurantSearch.new({}).restaurants.map(&:name)

    assert_includes names, "Cantina da Nonna"
    assert_not_includes names, "Pizzaria Pendente"   # pendente
    assert_not_includes names, "Bistrô Sem Preço"    # sem faixa de preço
    assert_not_includes names, "Osteria Fiore"       # sem tag de ocasião
  end

  test "critério em branco é ignorado (RN-C01)" do
    search = RestaurantSearch.new(city_id: "", min_rating: nil, vibes: [ "" ])

    assert_equal({ city_id: nil, min_rating: nil, price_range: nil,
                   cuisines: [], occasions: [], vibes: [], amenities: [] }, search.criteria)
    assert_includes search.restaurants, restaurants(:cantina)
  end

  test "filtra pela cidade" do
    create_restaurant(name: "Curitibano", city: :curitiba)

    names = RestaurantSearch.new(city_id: cities(:maringa).id).restaurants.map(&:name)

    assert_includes names, "Cantina da Nonna"
    assert_not_includes names, "Curitibano"
  end

  test "filtra pela nota mínima" do
    create_restaurant(name: "Nota Baixa", average_rating: 3.9)

    names = RestaurantSearch.new(min_rating: "4.0").restaurants.map(&:name)

    assert_includes names, "Cantina da Nonna"
    assert_not_includes names, "Nota Baixa"
  end

  test "comodidade é obrigatória: precisa ter todas as pedidas" do
    create_restaurant(name: "Com Estacionamento", tags: %i[romantico aconchegante estacionamento])

    names = RestaurantSearch.new(amenities: [ tags(:estacionamento).id ]).restaurants.map(&:name)

    assert_equal [ "Com Estacionamento" ], names
  end

  test "culinária não elimina ninguém, só pontua (RN-C02)" do
    create_restaurant(name: "Francês")

    names = RestaurantSearch.new(cuisines: [ tags(:italiana).id ]).restaurants.map(&:name)

    assert_includes names, "Francês"
  end

  test "ordena pela nota, da maior para a menor" do
    create_restaurant(name: "Nota 4.9", average_rating: 4.9)

    names = RestaurantSearch.new({}).restaurants.map(&:name)

    assert_equal [ "Nota 4.9", "Cantina da Nonna" ], names
  end

  # Erro 422
  test "aponta os campos inválidos" do
    search = RestaurantSearch.new(city_id: 999_999, price_range: 7, min_rating: "abc",
                                  cuisines: [ tags(:aconchegante).id ])

    assert_not search.valid?
    assert_equal %w[min_rating city_id price_range cuisines], search.invalid_fields
  end

  test "critérios válidos não têm campo inválido" do
    search = RestaurantSearch.new(city_id: cities(:maringa).id, price_range: "2",
                                  vibes: [ tags(:aconchegante).id ])

    assert search.valid?
  end
end

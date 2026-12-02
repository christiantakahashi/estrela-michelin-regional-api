require "test_helper"

# Fluxo 5c: nenhum resultado → sugerir o critério que, removido, traz mais restaurantes.
class RestaurantSearchSuggestionTest < ActiveSupport::TestCase
  test "com resultados não há sugestão" do
    assert_nil RestaurantSearch.new(city_id: cities(:maringa).id).suggestion
  end

  test "sugere o critério que devolve mais restaurantes" do
    create_restaurant(name: "Curitiba 1", city: :curitiba, tags: %i[romantico aconchegante estacionamento])
    create_restaurant(name: "Curitiba 2", city: :curitiba, tags: %i[romantico aconchegante estacionamento])

    # Maringá + estacionamento: ninguém. Sem a cidade voltam 2; sem a comodidade volta 1.
    search = RestaurantSearch.new(city_id: cities(:maringa).id, amenities: [ tags(:estacionamento).id ])

    assert_empty search.results
    assert_equal({ remove: "city_id", would_return: 2 }, search.suggestion)
  end

  test "no empate vence o critério mais restritivo da SUGGESTION_ORDER" do
    create_restaurant(name: "Nota Alta", average_rating: 4.9)
    create_restaurant(name: "Com Estacionamento", average_rating: 4.0,
                      tags: %i[romantico aconchegante estacionamento])

    # Ninguém tem nota 4.9 E estacionamento. Sem a nota volta 1; sem a comodidade
    # também volta 1. Empate: min_rating vem antes de amenities na SUGGESTION_ORDER.
    search = RestaurantSearch.new(min_rating: "4.9", amenities: [ tags(:estacionamento).id ])

    assert_empty search.results
    assert_equal({ remove: "min_rating", would_return: 1 }, search.suggestion)
  end
end

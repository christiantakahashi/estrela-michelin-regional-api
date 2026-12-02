require "test_helper"

# RN-C02 (compatibilidade, corte de 40%) e fluxo 1a.
# Monta o cenário do roteiro de demonstração: a Maria pede Jantar romântico +
# Aconchegante + Italiana + $$ em Maringá.
class RestaurantSearchCompatibilityTest < ActiveSupport::TestCase
  setup do
    francesa = Tag.create!(name: "Francesa", category: :cuisine)
    amigos = Tag.create!(name: "Encontro com amigos", category: :occasion)
    animado = Tag.create!(name: "Animado", category: :vibe)

    # Fixture cantina: Italiana + Jantar romântico + Aconchegante, $$, nota 4.6.
    @tulipa = create_restaurant(name: "Casa Tulipa", price_range: 3, average_rating: 4.4,
                                tags: %i[romantico aconchegante])
    @tulipa.tags << francesa
    @forneria = create_restaurant(name: "Forneria 44", price_range: 2, average_rating: 4.3,
                                  tags: %i[italiana])
    @forneria.tags << [ amigos, animado ]
    @boteco = create_restaurant(name: "Boteco", price_range: 1, average_rating: 4.8, tags: [])
    @boteco.tags << [ amigos, animado ]
  end

  def maria_search
    RestaurantSearch.new(city_id: cities(:maringa).id,
                         occasions: [ tags(:romantico).id ],
                         vibes: [ tags(:aconchegante).id ],
                         cuisines: [ tags(:italiana).id ],
                         price_range: 2)
  end

  test "cenário da Maria: 100%, 68% e 40%, nessa ordem" do
    results = maria_search.results

    assert_equal [ [ "Cantina da Nonna", 100 ], [ "Casa Tulipa", 68 ], [ "Forneria 44", 40 ] ],
                 results.map { |item| [ item.restaurant.name, item.compatibility ] }
    assert_equal "compatibility", maria_search.ordering
  end

  test "faixa de preço vizinha vale metade" do
    # Casa Tulipa é $$$ e a Maria pediu $$: (30 + 30 + 0 + 15 × 0,5) ÷ 100 = 67,5 → 68.
    assert_equal 68, maria_search.compatibility(@tulipa)
  end

  test "abaixo de 40% sai da lista" do
    # Boteco: nenhuma tag pedida e preço $ (vizinho do $$): 15 × 0,5 ÷ 100 = 8%.
    assert_equal 8, maria_search.compatibility(@boteco)
    assert_not_includes maria_search.results.map(&:restaurant), @boteco
  end

  test "só os critérios informados entram na conta" do
    # Só vibe Aconchegante: quem tem a vibe tem 100%, mesmo sendo francês.
    search = RestaurantSearch.new(vibes: [ tags(:aconchegante).id ])

    assert_equal 100, search.compatibility(@tulipa)
  end

  test "matched_tags lista culinária, ocasião e vibe que bateram" do
    cantina = maria_search.results.first

    assert_equal [ "Italiana", "Jantar romântico", "Aconchegante" ], cantina.matched_tags
  end

  # Fluxo 1a
  test "sem ocasião nem vibe ordena pela nota e não tem porcentagem" do
    search = RestaurantSearch.new(cuisines: [ tags(:italiana).id ], price_range: 2)

    assert_equal "rating", search.ordering
    assert search.results.all? { |item| item.compatibility.nil? }
    assert_equal [ "Boteco", "Cantina da Nonna", "Casa Tulipa", "Forneria 44" ],
                 search.results.map { |item| item.restaurant.name }   # 4.8, 4.6, 4.4, 4.3
  end
end

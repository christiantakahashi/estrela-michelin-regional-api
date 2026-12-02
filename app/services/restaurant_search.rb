# UC-C04 Buscar restaurantes por contexto.
#
# Toda a regra da busca fica nesta classe (um "service"); o controller só
# entrega os parâmetros e devolve o JSON. As etapas seguem o diagrama de
# sequência do caso de uso:
#
#   1. normalizar os critérios: o que veio vazio é ignorado (RN-C01)
#   2. partir da base elegível (RN-E05): Restaurant.eligible
#   3. aplicar as restrições: cidade, nota mínima e comodidades
#   4. calcular a compatibilidade de cada restaurante (RN-C02)
#   5. tirar quem ficou abaixo de 40% e ordenar pela compatibilidade
#      (sem ocasião nem vibe não há contexto: ordena pela nota, fluxo 1a)
#   6. sem nenhum resultado: sugerir qual critério remover (fluxo 5c)
class RestaurantSearch
  # Critérios que são listas de ids de tag, com a categoria de cada um.
  TAG_CRITERIA = {
    cuisines: :cuisine,
    occasions: :occasion,
    vibes: :vibe,
    amenities: :amenity
  }.freeze

  # RN-C02: peso de cada critério na compatibilidade (combinado pelo grupo).
  WEIGHTS = { occasions: 30, vibes: 30, cuisines: 25, price_range: 15 }.freeze

  # Abaixo desta compatibilidade o restaurante sai da lista (RN-C02).
  MINIMUM_COMPATIBILITY = 40

  # Ordem das tags coincidentes no cartão: culinária, ocasião, vibe.
  # (Comodidade é restrição e preço não é tag, então não entram.)
  MATCHED_TAG_ORDER = %i[cuisines occasions vibes].freeze

  # Fluxo 5c: desempate da sugestão quando dois critérios devolveriam o mesmo
  # número de restaurantes. Vem primeiro o mais restritivo (o que o cliente
  # provavelmente aceita afrouxar). Os nomes são os que o front usa.
  SUGGESTION_ORDER = %i[min_rating amenities city_id price_range cuisines vibes occasions].freeze

  # Um restaurante do resultado, com o que o cartão do front mostra.
  Item = Struct.new(:restaurant, :compatibility, :matched_tags, keyword_init: true)

  attr_reader :criteria

  # +params+ é um hash com as chaves que o front manda:
  # city_id, min_rating, price_range, cuisines[], occasions[], vibes[], amenities[].
  def initialize(params = {})
    @malformed = []
    @criteria = normalize(params.to_h.symbolize_keys)
  end

  # Restaurantes que passam pelas restrições, da maior para a menor nota.
  # Culinária, ocasião, vibe e preço NÃO eliminam ninguém: na RN-C02 eles
  # só dão pontos de compatibilidade.
  def restaurants
    scope = Restaurant.eligible.includes(:city, :tags)
    scope = scope.where(city_id: criteria[:city_id]) if criteria[:city_id]
    scope = scope.where(average_rating: criteria[:min_rating]..) if criteria[:min_rating]

    # Comodidade é obrigatória: o restaurante precisa ter TODAS as pedidas.
    criteria[:amenities].each do |tag_id|
      scope = scope.where(id: RestaurantTag.where(tag_id: tag_id).select(:restaurant_id))
    end

    scope.sort_by { |restaurant| [ -restaurant.average_rating, restaurant.name ] }
  end

  # Cada restaurante que passou pelas restrições, com compatibilidade e tags.
  def items
    restaurants.map do |restaurant|
      Item.new(restaurant: restaurant,
               compatibility: compatibility(restaurant),
               matched_tags: matched_tags(restaurant))
    end
  end

  # O resultado final: sem quem ficou abaixo de 40%, do mais compatível para o
  # menos. Empate na compatibilidade: maior nota primeiro, depois o nome.
  # No fluxo 1a a compatibilidade é nil: ninguém é cortado e vale só a nota.
  def results
    @results ||= items
      .reject { |item| item.compatibility && item.compatibility < MINIMUM_COMPATIBILITY }
      .sort_by { |item| [ -(item.compatibility || 0), -item.restaurant.average_rating, item.restaurant.name ] }
  end

  # Fluxo 5c: quando a busca não acha nada, refaz a busca tirando UM critério
  # por vez e sugere o que traria mais restaurantes de volta.
  # Devolve { remove: "amenities", would_return: 3 } ou nil.
  def suggestion
    return nil if results.any?

    options = SUGGESTION_ORDER.filter_map do |key|
      next unless informed?(key)

      count = RestaurantSearch.new(criteria.merge(key => criteria[key].is_a?(Array) ? [] : nil)).results.size
      { remove: key.to_s, would_return: count } if count.positive?
    end

    # O que devolve mais; no empate, o primeiro da SUGGESTION_ORDER (max_by mantém o primeiro).
    options.max_by { |option| option[:would_return] }
  end

  # Fluxo 1a: sem ocasião nem vibe não há "contexto" para pontuar.
  def context?
    informed?(:occasions) || informed?(:vibes)
  end

  # O que o front mostra acima da lista: "por compatibilidade" ou "por nota".
  def ordering
    context? ? "compatibility" : "rating"
  end

  # RN-C02: média ponderada SÓ dos critérios informados, de 0 a 100.
  #   compatibilidade = 100 × Σ(peso × pontuação) ÷ Σ(pesos informados)
  # Ex.: Casa Tulipa na busca da Maria = (30×1 + 30×1 + 25×0 + 15×0,5) ÷ 100 = 68%.
  # Sem contexto (fluxo 1a), não há porcentagem: nil, e o front esconde o "%".
  def compatibility(restaurant)
    return nil unless context?

    weights = WEIGHTS.select { |key, _| informed?(key) }
    points = weights.sum { |key, weight| weight * score(restaurant, key) }
    (100 * points / weights.values.sum).round
  end

  # Nomes das tags do restaurante que bateram com o que foi pedido.
  def matched_tags(restaurant)
    MATCHED_TAG_ORDER.flat_map do |key|
      restaurant.tags.select { |tag| criteria[key].include?(tag.id) }.map(&:name).sort
    end
  end

  # Campos com valor inválido. Se houver algum, o controller responde 422:
  # { "error": "invalid_params", "fields": ["city_id"] }.
  def invalid_fields
    fields = @malformed.dup
    fields << :city_id if criteria[:city_id] && !City.exists?(criteria[:city_id])
    fields << :min_rating if criteria[:min_rating] && !(0..5).cover?(criteria[:min_rating])
    fields << :price_range if criteria[:price_range] && !Restaurant::PRICE_RANGES.include?(criteria[:price_range])

    # Tag que não existe, ou que é de outra categoria (ex.: id de vibe em cuisines[]).
    TAG_CRITERIA.each do |key, category|
      ids = criteria[key]
      fields << key if ids.any? && Tag.where(id: ids, category: category).count != ids.size
    end

    fields.uniq.map(&:to_s)
  end

  def valid?
    invalid_fields.empty?
  end

  private

  def informed?(key)
    value = criteria[key]
    value.is_a?(Array) ? value.any? : !value.nil?
  end

  # Pontuação de 0 a 1 do restaurante num critério.
  def score(restaurant, key)
    key == :price_range ? price_score(restaurant) : tag_score(restaurant, key)
  end

  # Fração das tags pedidas que o restaurante tem (2 de 2 vibes = 1; 1 de 2 = 0,5).
  # Rational guarda a fração exata (1/2), sem erro de arredondamento do float.
  def tag_score(restaurant, key)
    wanted = criteria[key]
    owned = restaurant.tags.count { |tag| wanted.include?(tag.id) }
    Rational(owned, wanted.size)
  end

  # Faixa pedida = 1; faixa vizinha (um $ a mais ou a menos) = 0,5; o resto = 0.
  def price_score(restaurant)
    distance = (restaurant.price_range - criteria[:price_range]).abs
    return 1r if distance.zero?
    return 1/2r if distance == 1

    0r
  end

  # RN-C01: critério ausente ou em branco vira nil (ou lista vazia) e não filtra.
  def normalize(params)
    {
      city_id: to_integer(params[:city_id], :city_id),
      min_rating: to_decimal(params[:min_rating], :min_rating),
      price_range: to_integer(params[:price_range], :price_range),
      **TAG_CRITERIA.keys.index_with { |key| to_integer_list(params[key], key) }
    }
  end

  def to_integer(value, key)
    return nil if value.blank?

    Integer(value.to_s.strip, exception: false).tap { |number| @malformed << key if number.nil? }
  end

  def to_decimal(value, key)
    return nil if value.blank?

    Float(value.to_s.strip, exception: false).tap { |number| @malformed << key if number.nil? }
  end

  def to_integer_list(values, key)
    Array(values).reject(&:blank?).filter_map { |value| to_integer(value, key) }.uniq
  end
end

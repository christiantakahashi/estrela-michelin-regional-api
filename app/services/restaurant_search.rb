# UC-C04 Buscar restaurantes por contexto.
#
# Toda a regra da busca fica nesta classe (um "service"); o controller só
# entrega os parâmetros e devolve o JSON. As etapas seguem o diagrama de
# sequência do caso de uso:
#
#   1. normalizar os critérios: o que veio vazio é ignorado (RN-C01)
#   2. partir da base elegível (RN-E05): Restaurant.eligible
#   3. aplicar as restrições: cidade, nota mínima e comodidades
class RestaurantSearch
  # Critérios que são listas de ids de tag, com a categoria de cada um.
  TAG_CRITERIA = {
    cuisines: :cuisine,
    occasions: :occasion,
    vibes: :vibe,
    amenities: :amenity
  }.freeze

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

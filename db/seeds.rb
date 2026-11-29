# Dados de exemplo da busca do UC-C04. O cadastro e a aprovação de
# restaurantes (UC-E03, UC-E04, UC-A01) ficam fora desta entrega, então
# tudo entra por aqui.
#
# Pode rodar quantas vezes quiser (bin/rails db:seed): o find_or_create_by!
# procura antes de criar, então nada é duplicado.

# Cidades do filtro de região (a busca não usa mapa).
CITIES = [
  { name: "Maringá",  state: "PR" },
  { name: "Londrina", state: "PR" },
  { name: "Curitiba", state: "PR" }
].freeze

# As opções de cada caixinha do front, agrupadas pela categoria do enum de Tag.
TAGS = {
  cuisine:  [ "Italiana", "Japonesa", "Brasileira", "Árabe", "Vegetariana", "Peruana", "Francesa" ],
  occasion: [ "Jantar romântico", "Com a família", "Almoço de negócios", "Comemoração", "Encontro com amigos" ],
  vibe:     [ "Aconchegante", "Animado", "Tranquilo", "Elegante", "Descontraído" ],
  amenity:  [ "Estacionamento", "Acessível", "Aceita reserva", "Área externa", "Wi-Fi" ]
}.freeze

ActiveRecord::Base.transaction do
  CITIES.each { |attributes| City.find_or_create_by!(**attributes) }

  TAGS.each do |category, names|
    names.each { |name| Tag.find_or_create_by!(name: name, category: category) }
  end
end

puts "#{City.count} cidades, #{Tag.count} tags."

class CreateSearchHistories < ActiveRecord::Migration[8.1]
  def change
    create_table :search_histories do |t|
      # Quem buscou. Sem login neste trabalho, o front manda um id próprio no
      # cabeçalho X-Client-Id (simula o cliente logado da RN-C09).
      t.string :client_id, null: false
      # Os critérios da busca, guardados como JSON: {"city_id": 1, "vibes": [13], ...}
      t.json :criteria, null: false, default: {}

      t.timestamps
    end

    # Toda consulta do histórico é "as buscas DESTE cliente, das mais novas".
    add_index :search_histories, [ :client_id, :created_at ]
  end
end

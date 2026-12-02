# RN-C09: guarda as buscas de cada cliente (as 50 mais recentes).
class SearchHistory < ApplicationRecord
  LIMIT_PER_CLIENT = 50

  validates :client_id, presence: true

  scope :for_client, ->(client_id) { where(client_id: client_id) }
  scope :most_recent_first, -> { order(created_at: :desc, id: :desc) }

  # Grava a busca e apaga as mais antigas que passarem do limite.
  # Sem client_id (cliente não identificado), não grava nada.
  def self.record(client_id:, criteria:)
    return nil if client_id.blank?

    transaction do
      history = create!(client_id: client_id, criteria: criteria)

      keep = for_client(client_id).most_recent_first.limit(LIMIT_PER_CLIENT).pluck(:id)
      for_client(client_id).where.not(id: keep).delete_all

      history
    end
  end
end

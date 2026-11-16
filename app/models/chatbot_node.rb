class ChatbotNode
  include ActiveModel::Model

  attr_accessor :id, :titulo, :mensaje, :ejemplo, :opciones

  NODES_FILE = Rails.root.join("config", "chatbot_nodes.yml")

  def self.all_raw
    @all_raw ||= YAML.load_file(NODES_FILE)
  end

  def self.reload!
    @all_raw = YAML.load_file(NODES_FILE)
  end

  def self.find(node_id)
    raw = all_raw[node_id.to_s] || all_raw["inicio"]
    new(
      id: raw["id"],
      titulo: raw["titulo"],
      mensaje: Array(raw["mensaje"]),
      ejemplo: raw["ejemplo"],
      opciones: Array(raw["opciones"])
    )
  end

  def self.default
    find("inicio")
  end
end

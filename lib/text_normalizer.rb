module TextNormalizer
  CON_TILDE = "ÁÉÍÓÚÜ"
  SIN_TILDE = "AEIOUU"

  def self.normalize(text)
    text.to_s
      .upcase
      .tr(CON_TILDE, SIN_TILDE)
      .gsub(/[^A-ZÑ]/, "")
  end
end

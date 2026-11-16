module ChatbotHelper
  def format_chatbot_text(text)
    return "" if text.blank?

    # Escapar HTML antes de procesar
    escaped = ERB::Util.html_escape(text)

    # Reemplazar **negrita** por <strong>
    formatted = escaped.gsub(/\*\*(.*?)\*\*/, '<strong>\1</strong>')

    # Reemplazar *cursiva* por <em>
    formatted = formatted.gsub(/\*(.*?)\*/, '<em>\1</em>')

    # Reemplazar `codigo` por <code>
    formatted = formatted.gsub(/`(.*?)`/, '<code class="px-1 rounded" style="background-color: var(--rb-tag-bg); color: var(--rb-ruby);">\1</code>')

    sanitize(formatted, tags: %w[strong em code span], attributes: %w[class style])
  end
end

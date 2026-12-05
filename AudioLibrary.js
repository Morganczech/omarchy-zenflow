const categories = ["Custom Library", "Deep Calm", "Forest", "Ocean", "Rain", "Zen Garden", "Space", "Meditation"]
function local(url, folder) {
    const value = String(url)
    if (!/^file:\/\/\/(?!\/)/i.test(value) || /[?#]/.test(value)) return ""
    try {
        const path = decodeURIComponent(value.slice(7))
        if (path.startsWith("//") || /[\x00-\x1f]/.test(path) || path.split("/").includes("..")) return ""
        if (!folder && !/\.(opus|ogg|mp3|flac|wav)$/i.test(path)) return ""
        return value
    } catch (_) { return "" }
}
function merge(previous, urls, category) {
    const tracks = []
    const seen = new Set()
    function add(url, group) {
        const path = local(url, false)
        if (!path || seen.has(path)) return
        seen.add(path)
        tracks.push({url: path, category: categories.includes(group) ? group : categories[0]})
    }
    if (Array.isArray(previous))
        for (const track of previous) if (track) add(track.url, track.category)
    for (const url of urls) add(url, category)
    return tracks
}

// A pack is a flat local directory. Its selected category applies to every track.
function packTracks(urls) {
    if (!urls.some(url => /\/LICENSE\.md$/.test(String(url)))) return []
    return merge([], urls, categories[0]).map(t => t.url)
}

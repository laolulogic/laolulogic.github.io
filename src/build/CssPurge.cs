// Used by build.ps1: keeps only the CSS rules a page can use, so each page ships a small inline stylesheet.
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;

public static class CssPurge {
  static readonly Regex Cls = new Regex(@"\.(-?[A-Za-z_][\w-]*)");
  static readonly Regex Pseudo = new Regex(@":(not|has|where|is)\([^()]*(\([^()]*\)[^()]*)*\)");

  static HashSet<string> Words(string s) {
    var h = new HashSet<string>();
    foreach (Match m in Regex.Matches(s, @"[A-Za-z_-][\w-]*")) h.Add(m.Value);
    return h;
  }

  static bool Used(string selector, HashSet<string> words) {
    foreach (Match m in Cls.Matches(Pseudo.Replace(selector, ""))) if (!words.Contains(m.Groups[1].Value)) return false;
    return true;
  }

  static string Walk(string css, HashSet<string> words) {
    var o = new StringBuilder();
    int i = 0;
    while (i < css.Length) {
      int b = i, paren = 0; char quote = '\0';
      for (; b < css.Length; b++) {
        char c = css[b];
        if (quote != '\0') { if (c == quote) quote = '\0'; }
        else if (c == '"' || c == '\'') quote = c;
        else if (c == '(') paren++;
        else if (c == ')') paren--;
        else if (paren == 0 && (c == '{' || c == ';')) break;
      }
      if (b >= css.Length) break;
      string head = css.Substring(i, b - i).Trim();
      if (css[b] == ';') { o.Append(head).Append(';'); i = b + 1; continue; }

      int depth = 1, e = b + 1; quote = '\0';
      for (; e < css.Length && depth > 0; e++) {
        char c = css[e];
        if (quote != '\0') { if (c == quote) quote = '\0'; }
        else if (c == '"' || c == '\'') quote = c;
        else if (c == '{') depth++;
        else if (c == '}') depth--;
      }
      string body = css.Substring(b + 1, e - b - 2);
      i = e;

      if (head.StartsWith("@media") || head.StartsWith("@supports")) {
        string inner = Walk(body, words);
        if (inner.Length > 0) o.Append(head).Append('{').Append(inner).Append('}');
      } else if (head.StartsWith("@")) {
        o.Append(head).Append('{').Append(body).Append('}');
      } else if (body.Length > 0) {
        var keep = new List<string>();
        int start = 0, p = 0;
        for (int k = 0; k <= head.Length; k++) {
          if (k == head.Length || (head[k] == ',' && p == 0)) {
            string one = head.Substring(start, k - start);
            if (Used(one, words)) keep.Add(one);
            start = k + 1;
          } else if (head[k] == '(') p++;
          else if (head[k] == ')') p--;
        }
        if (keep.Count > 0) o.Append(string.Join(",", keep.ToArray())).Append('{').Append(body).Append('}');
      }
    }
    return o.ToString();
  }

  public static string Run(string css, string html, string jsStrings) {
    var words = Words(html);
    words.UnionWith(Words(jsStrings));
    string r = Walk(css, words);
    // drop animations nothing refers to any more
    foreach (Match m in Regex.Matches(r, @"@keyframes ([\w-]+)\{(?:[^{}]+\{[^{}]*\})+\}")) {
      if (Regex.Matches(r, @"(?<![\w-])" + Regex.Escape(m.Groups[1].Value) + @"(?![\w-])").Count < 2) r = r.Replace(m.Value, "");
    }
    return r;
  }
}

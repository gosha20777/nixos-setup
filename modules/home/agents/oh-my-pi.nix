# Oh My Pi (omp) — Terminal AI coding agent.
{
  config,
  inputs,
  lib,
  pkgs,
  systemSettings,
  ...
}:
let
  theme = import ../../themes/${systemSettings.theme};
in
{
  home.packages = [
    inputs.omp.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # Everforest Warm theme for oh-my-pi
  home.file.".omp/agent/themes/everforest-warm.json".text = builtins.toJSON theme.omp;
  xdg.configFile."omp/agent/themes/everforest-warm.json".text = builtins.toJSON theme.omp;

  # antigravity-cli: Google's backend answers 429 RESOURCE_EXHAUSTED to omp's stock
  # system prompt (line 1 persona + the hashline edit tool text). A per-model template
  # (line 1 reworded) plus the `replace` edit variant avoid both; other models are untouched.
  # Template is a snapshot of omp's system-prompt.md; refresh it when upgrading omp.
  home.file.".omp/agent/prompts/antigravity-cli.md".source =
    ../../data/omp/antigravity-system-prompt.md;
  sops = lib.mkIf systemSettings.sops.enable {
    secrets = {
      openrouter_api_key = { };
      ollama_api_key = { };
      ollama_base_url = { };
      exa_api_key = { };
      tavily_api_key = { };
    };

    templates."omp-env" = {
      path = "${config.home.homeDirectory}/.omp/agent/.env";
      content = ''
        OPENROUTER_API_KEY=${config.sops.placeholder.openrouter_api_key}
        OLLAMA_API_KEY=${config.sops.placeholder.ollama_api_key}
        OLLAMA_BASE_URL=${config.sops.placeholder.ollama_base_url}
        EXA_API_KEY=${config.sops.placeholder.exa_api_key}
        TAVILY_API_KEY=${config.sops.placeholder.tavily_api_key}
      '';
    };

    templates."omp-models" = {
      path = "${config.home.homeDirectory}/.omp/agent/models.yml";
      content = ''
        providers:
          ollama:
            baseUrl: "${config.sops.placeholder.ollama_base_url}"
            apiKey: OLLAMA_API_KEY
            api: openai-completions
            headers:
              Authorization: "Bearer ${config.sops.placeholder.ollama_api_key}"
            discovery:
              type: ollama
            modelOverrides:
              "qwen-3.8-mtp:latest":
                name: "Qwen 3.8 27B"
      '';
    };
  };

  # Writable base config seed for omp (same pattern as starship.nix).
  # omp mutates config.yml in place on settings/model/theme changes, so
  # this file cannot be a read-only store symlink (which would break on atomic rename).
  # Re-seeded only when the base config definition in Nix changes.
  home.activation.ompConfigSeed = {
    after = [ "writeBoundary" ];
    before = [ ];
    data =
      let
        baseConfig = pkgs.writeText "omp-config.yml" ''
          modelRoles:
            default: antigravity-cli/gemini-4-hydrogen:medium
            slow: antigravity-cli/gemini-4-neon:medium
            commit: antigravity-cli/gemini-4-hydrogen:low
            plan: antigravity-cli/gemini-4-neon:medium
            smol: antigravity-cli/gemini-4-hydrogen:low
            advisor: anthropic/claude-sonnet-5-5:medium
            web: google/gemini-2.5-flash
            task: antigravity-cli/gemini-4-hydrogen:medium
            tiny: antigravity-cli/gemini-4-hydrogen:low
            vision: antigravity-cli/gemini-4-hydrogen:low
            memory: antigravity-cli/gemini-4-hydrogen:low
          symbolPreset: nerd
          composer:
            shape: pi
          theme:
            dark: everforest-warm
          setupVersion: 3
          secrets:
            enabled: on
          bashInterceptor:
            enabled: true
          bash:
            patterns:
              - match: rm -rf *
                approval: deny
              - match: "*remove *"
                approval: deny
              - match: sudo *
                approval: prompt
              - match: "*install *"
                approval: prompt
              - match: git add *
                approval: prompt
              - match: git push *
                approval: prompt
          disabledProviders:
            - claude
            - codex
            - gemini
            - opencode
            - cursor
          tools:
            approvalMode: yolo
            approval:
              computer: deny
              generate_image: deny
              security_scan: deny
          cycleOrder:
            - smol
            - default
            - slow
          exa:
            enabled: true
          task:
            maxConcurrency: 4
            maxRecursionDepth: 2
            maxEffort: max
          commands:
            enableOpencodeProject: false
            enableOpencodeUser: false
            enableClaudeProject: false
            enableClaudeUser: false
          defaultThinkingLevel: high
          retry:
            fallbackChains:
              web:
                - web/exa
                - web/tavily
                - web/startpage
                - web/google
                - google-antigravity/gemini-2.5-flash
                - web/firecrawl
                - web/ollama
                - web/duckduckgo
                - web/ecosia
                - web/mojeek
                - web/public
          systemPromptTemplates:
            "antigravity-cli/": ~/.omp/agent/prompts/antigravity-cli.md
          edit:
            modelVariants:
              "antigravity-cli/": replace
          dev:
            autoqaConsent: granted
          modelPresets:
            claude:
              modelRoles:
                default: anthropic/claude-sonnet-5-5:medium
                slow: anthropic/claude-opus-5-5:medium
                commit: anthropic/claude-haiku-5-5:low
                plan: anthropic/claude-opus-5-5:medium
                smol: opencode-go/qwen3.8-flash:medium
                advisor: antigravity-cli/gemini-4-neon:low
                web: google/gemini-2.5-flash
                task: antigravity-cli/gemini-4-hydrogen:medium
                tiny: anthropic/claude-haiku-5-5:low
                vision: anthropic/claude-sonnet-5-5:low
                memory: antigravity-cli/gemini-4-hydrogen:low
              defaultThinkingLevel: high
            gpt:
              modelRoles:
                default: openai-codex/gpt-6.1-terra:medium
                slow: openai-codex/gpt-6.2-sol:medium
                commit: opencode-go/claude-haiku-5-5:low
                plan: openai-codex/gpt-6.2-sol:medium
                smol: opencode-go/qwen3.8-flash:medium
                advisor: antigravity-cli/gemini-4-neon:low
                web: google/gemini-2.5-flash
                task: antigravity-cli/gemini-4-hydrogen:medium
                tiny: opencode-go/claude-haiku-5-5:low
                vision: openai-codex/gpt-6.1-terra:low
                memory: antigravity-cli/gemini-4-hydrogen:low
              defaultThinkingLevel: high
            gemini:
              modelRoles:
                default: antigravity-cli/gemini-4-hydrogen:medium
                slow: antigravity-cli/gemini-4-neon:medium
                commit: antigravity-cli/gemini-4-hydrogen:low
                plan: antigravity-cli/gemini-4-neon:medium
                smol: antigravity-cli/gemini-4-hydrogen:low
                advisor: anthropic/claude-sonnet-5-5:medium
                web: google/gemini-2.5-flash
                task: antigravity-cli/gemini-4-hydrogen:medium
                tiny: antigravity-cli/gemini-4-hydrogen:low
                vision: antigravity-cli/gemini-4-hydrogen:low
                memory: antigravity-cli/gemini-4-hydrogen:low
              defaultThinkingLevel: high
          memory:
            backend: mnemopi
          mnemopi:
            embeddingVariant: multilingual
        '';
      in
      ''
        DEST="$HOME/.omp/agent/config.yml"
        STAMP="$HOME/.omp/agent/.config-base-src"
        SRC="${baseConfig}"
        ${pkgs.coreutils}/bin/mkdir -p "$(${pkgs.coreutils}/bin/dirname "$DEST")"
        if [ ! -f "$DEST" ] || \
           [ "$(${pkgs.coreutils}/bin/cat "$STAMP" 2>/dev/null)" != "$SRC" ]; then
          ${pkgs.coreutils}/bin/rm -f "$DEST"
          ${pkgs.coreutils}/bin/install -m 0600 "$SRC" "$DEST"
          printf '%s' "$SRC" > "$STAMP"
        fi
      '';
  };
}

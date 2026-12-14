{
  vars,
  ...
}:
{
  hm'.programs = {
    git = {
      enable = true;
      lfs.enable = true;
      settings = {
        user = {
          name = vars.fullName;
          inherit (vars) email;
        };

        diff.algorithm = "histogram";
        fetch.prune = true;
        init.defaultBranch = "main";
        log.date = "iso";
        merge.conflictStyle = "zdiff3";
        pull.rebase = true;
        push.autoSetupRemote = true;
        rebase.autoStash = true;
        rerere.enabled = true;
      };
    };

    delta = {
      enable = true;
      enableGitIntegration = true;
      options = {
        diff-so-fancy = true;
        line-numbers = true;
      };
    };
  };

  hm'.home.shellAliases.gs = "git status";
}

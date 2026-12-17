{
  vars,
  ...
}:
{
  hm' = {
    programs.git = {
      enable = true;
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

    home.shellAliases.gs = "git status";
  };
}

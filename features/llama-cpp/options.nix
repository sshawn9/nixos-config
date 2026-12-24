{ lib, ... }:
{
  options.features.llama-cpp.enable = lib.mkEnableOption "llama.cpp inference tools and server";
}

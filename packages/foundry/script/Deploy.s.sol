//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import { DeployCLAWDBounty } from "./DeployCLAWDBounty.s.sol";

contract DeployScript is ScaffoldETHDeploy {
  function run() external {
    DeployCLAWDBounty deployBounty = new DeployCLAWDBounty();
    deployBounty.run();
  }
}

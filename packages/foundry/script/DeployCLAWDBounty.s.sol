// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./DeployHelpers.s.sol";
import "../contracts/CLAWDBounty.sol";

contract DeployCLAWDBounty is ScaffoldETHDeploy {
    function run() external ScaffoldEthDeployerRunner {
        address clawdToken = 0x9f86dB9fc6f7c9408e8Fda3Ff8ce4e78ac7a6b07;
        uint256 burnBps_ = 500;  // 5% burned on completion
        address owner = 0x11ce532845cE0eAcdA41f72FDc1C88c335981442;

        CLAWDBounty bounty = new CLAWDBounty(clawdToken, burnBps_, owner);
        console.logString(string.concat("CLAWDBounty deployed at: ", vm.toString(address(bounty))));
    }
}

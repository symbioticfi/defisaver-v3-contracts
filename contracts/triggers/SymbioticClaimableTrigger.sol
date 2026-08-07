// SPDX-License-Identifier: MIT

pragma solidity =0.8.24;

import { AdminAuth } from "../auth/AdminAuth.sol";
import { ITrigger } from "../interfaces/core/ITrigger.sol";
import { ISymbioticVaultV2 } from "../interfaces/protocols/symbiotic/ISymbioticVaultV2.sol";
import {
    ISymbioticWithdrawalQueue
} from "../interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";

/// @title Trigger contract that checks if a Symbiotic V2 withdrawal request has enough claimable assets
contract SymbioticClaimableTrigger is ITrigger, AdminAuth {
    /// @param vault address of the Symbiotic V2 vault
    /// @param tokenId id of the ERC-721 withdrawal request token
    /// @param minAssets minimum amount of claimable assets to trigger on, 0 is treated as 1
    struct SubParams {
        address vault;
        uint256 tokenId;
        uint256 minAssets;
    }

    function isTriggered(bytes memory, bytes memory _subData) public view override returns (bool) {
        SubParams memory triggerSubData = parseSubInputs(_subData);

        ISymbioticWithdrawalQueue queue =
            ISymbioticWithdrawalQueue(ISymbioticVaultV2(triggerSubData.vault).withdrawalQueue());

        (uint256 claimableAssets,) = queue.claimable(triggerSubData.tokenId);

        uint256 minAssets = triggerSubData.minAssets > 1 ? triggerSubData.minAssets : 1;

        return claimableAssets >= minAssets;
    }

    function changedSubData(bytes memory _subData) public pure override returns (bytes memory) { }

    function isChangeable() public pure override returns (bool) {
        return false;
    }

    function parseSubInputs(bytes memory _subData) public pure returns (SubParams memory params) {
        params = abi.decode(_subData, (SubParams));
    }
}

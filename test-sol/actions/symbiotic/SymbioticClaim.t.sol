// SPDX-License-Identifier: MIT

pragma solidity =0.8.24;

import { ActionBase } from "../../../contracts/actions/ActionBase.sol";
import {
    ISymbioticWithdrawalQueue
} from "../../../contracts/interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";

import { SymbioticTestBase } from "./SymbioticTestBase.t.sol";
import { SymbioticEncode } from "../../utils/encode/SymbioticEncode.sol";
import { Addresses } from "../../utils/helpers/MainnetAddresses.sol";

contract TestSymbioticClaim is SymbioticTestBase {
    /*//////////////////////////////////////////////////////////////////////////
                                      TESTS
    //////////////////////////////////////////////////////////////////////////*/
    /// @notice Full recipe flow: request redeem -> fill queue -> claim with the tokenId
    /// @notice piped from the SymbioticRequestRedeem return value through paramMapping
    function test_should_claim_with_piped_tokenId() public {
        for (uint256 i = 0; i < vaults.length; ++i) {
            _baseTest(vaults[i], sender, true);
        }
    }

    function test_should_claim_direct_action_to_wallet() public {
        for (uint256 i = 0; i < vaults.length; ++i) {
            _baseTest(vaults[i], address(0), false);
        }
    }

    /*//////////////////////////////////////////////////////////////////////////
                                     HELPERS
    //////////////////////////////////////////////////////////////////////////*/
    function _baseTest(address _vault, address _to, bool _pipeTokenId) internal {
        ISymbioticWithdrawalQueue queue = getQueue(_vault);

        uint256 shares = depositIntoVault(_vault, DEPOSIT_AMOUNT_USDC);
        uint256 tokenId = requestRedeemViaWallet(_vault, shares);

        // make sure the queue is fully fillable, then fill it
        donateToVault(_vault, donationForFullFill(_vault));
        wallet.execute(
            address(cut_SymbioticQueueFill),
            executeActionCalldata(SymbioticEncode.queueFill(_vault), true),
            0
        );
        assertEq(queue.pendingShares(), 0);

        (uint256 claimableAssets, uint256 claimableShares) = queue.claimable(tokenId);
        assertGt(claimableAssets, 0);
        assertEq(claimableShares, shares);

        address assetReceiver = _to == address(0) ? walletAddr : _to;
        uint256 receiverUsdcBefore = balanceOf(Addresses.USDC_ADDR, assetReceiver);

        bytes memory executeActionCallData = _pipeTokenId
            ? _pipedClaimCalldata(_vault, tokenId, _to)
            : executeActionCalldata(SymbioticEncode.claim(_vault, tokenId, _to), true);

        wallet.execute(address(cut_SymbioticClaim), executeActionCallData, 0);

        // claimed assets landed on the receiver
        assertEq(
            balanceOf(Addresses.USDC_ADDR, assetReceiver), receiverUsdcBefore + claimableAssets
        );

        // request is fully claimed but the NFT stays with the wallet
        (uint256 requestedShares, uint256 sharesClaimed,) = queue.requests(tokenId);
        assertEq(sharesClaimed, requestedShares);
        assertEq(queue.ownerOf(tokenId), walletAddr);

        (uint256 claimableAssetsAfter,) = queue.claimable(tokenId);
        assertEq(claimableAssetsAfter, 0);
    }

    /// @dev Encodes SymbioticClaim.executeAction with tokenId zeroed out in params and
    /// @dev injected through paramMapping from the previous action's return value instead
    function _pipedClaimCalldata(address _vault, uint256 _tokenId, address _to)
        internal
        pure
        returns (bytes memory)
    {
        bytes32[] memory pipedReturnValues = new bytes32[](1);
        pipedReturnValues[0] = bytes32(_tokenId);

        uint8[] memory tokenIdParamMapping = new uint8[](3);
        tokenIdParamMapping[1] = 1; // inject returnValues[0] into Params.tokenId

        return abi.encodeWithSelector(
            ActionBase.executeAction.selector,
            SymbioticEncode.claim(_vault, 0, _to),
            new bytes32[](0),
            tokenIdParamMapping,
            pipedReturnValues
        );
    }
}

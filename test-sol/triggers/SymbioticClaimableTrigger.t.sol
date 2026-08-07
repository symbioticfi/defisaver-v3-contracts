// SPDX-License-Identifier: MIT

pragma solidity =0.8.24;

import { SymbioticClaimableTrigger } from "../../contracts/triggers/SymbioticClaimableTrigger.sol";
import {
    ISymbioticWithdrawalQueue
} from "../../contracts/interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";

import { SymbioticTestBase } from "../actions/symbiotic/SymbioticTestBase.t.sol";

contract TestSymbioticClaimableTrigger is SymbioticTestBase {
    /*//////////////////////////////////////////////////////////////////////////
                                CONTRACT UNDER TEST
    //////////////////////////////////////////////////////////////////////////*/
    SymbioticClaimableTrigger cut;

    /*//////////////////////////////////////////////////////////////////////////
                                  SETUP FUNCTION
    //////////////////////////////////////////////////////////////////////////*/
    function setUp() public override {
        super.setUp();
        cut = new SymbioticClaimableTrigger();
    }

    /*//////////////////////////////////////////////////////////////////////////
                                      TESTS
    //////////////////////////////////////////////////////////////////////////*/
    function test_trigger_on_claimable_request() public {
        for (uint256 i = 0; i < vaults.length; ++i) {
            address vault = vaults[i];
            ISymbioticWithdrawalQueue queue = getQueue(vault);

            uint256 shares = depositIntoVault(vault, DEPOSIT_AMOUNT_USDC);
            uint256 tokenId = requestRedeemAsSender(vault, shares);

            donateToVault(vault, donationForFullFill(vault));
            queue.fill();

            (uint256 claimableAssets,) = queue.claimable(tokenId);
            assertGt(claimableAssets, 0);

            assertTrue(_isTriggered(vault, tokenId, 0));
            assertTrue(_isTriggered(vault, tokenId, 1));
            assertTrue(_isTriggered(vault, tokenId, claimableAssets));
            assertFalse(_isTriggered(vault, tokenId, claimableAssets + 1));
        }
    }

    function test_not_triggered_when_nothing_claimable() public view {
        for (uint256 i = 0; i < vaults.length; ++i) {
            address vault = vaults[i];
            ISymbioticWithdrawalQueue queue = getQueue(vault);

            // not yet minted request has 0 claimable assets
            uint256 nonExistentTokenId = queue.totalRequests();

            // minAssets of 0 is floored to 1, so 0 claimable never triggers
            assertFalse(_isTriggered(vault, nonExistentTokenId, 0));
            assertFalse(_isTriggered(vault, nonExistentTokenId, 1));
        }
    }

    function test_not_triggered_after_full_claim() public {
        for (uint256 i = 0; i < vaults.length; ++i) {
            address vault = vaults[i];
            ISymbioticWithdrawalQueue queue = getQueue(vault);

            uint256 shares = depositIntoVault(vault, DEPOSIT_AMOUNT_USDC);
            uint256 tokenId = requestRedeemAsSender(vault, shares);

            donateToVault(vault, donationForFullFill(vault));
            queue.fill();

            assertTrue(_isTriggered(vault, tokenId, 0));

            prank(sender);
            queue.claim(tokenId, sender);

            assertFalse(_isTriggered(vault, tokenId, 0));
        }
    }

    /*//////////////////////////////////////////////////////////////////////////
                                     HELPERS
    //////////////////////////////////////////////////////////////////////////*/
    function _isTriggered(address _vault, uint256 _tokenId, uint256 _minAssets)
        internal
        view
        returns (bool)
    {
        SymbioticClaimableTrigger.SubParams memory subParams =
            SymbioticClaimableTrigger.SubParams({
                vault: _vault, tokenId: _tokenId, minAssets: _minAssets
            });

        return cut.isTriggered(abi.encode(), abi.encode(subParams));
    }
}

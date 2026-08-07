// SPDX-License-Identifier: MIT

pragma solidity =0.8.24;

import { IERC20 } from "../../../contracts/interfaces/token/IERC20.sol";
import {
    ISymbioticWithdrawalQueue
} from "../../../contracts/interfaces/protocols/symbiotic/ISymbioticWithdrawalQueue.sol";

import { SymbioticTestBase } from "./SymbioticTestBase.t.sol";
import { SymbioticEncode } from "../../utils/encode/SymbioticEncode.sol";

contract TestSymbioticRequestRedeem is SymbioticTestBase {
    /*//////////////////////////////////////////////////////////////////////////
                                      TESTS
    //////////////////////////////////////////////////////////////////////////*/
    function test_should_request_redeem() public {
        bool isDirect = false;
        bool takeMaxUint256 = false;

        for (uint256 i = 0; i < vaults.length; ++i) {
            _baseTest(vaults[i], isDirect, takeMaxUint256);
        }
    }

    function test_should_request_redeem_direct_action() public {
        bool isDirect = true;
        bool takeMaxUint256 = false;

        for (uint256 i = 0; i < vaults.length; ++i) {
            _baseTest(vaults[i], isDirect, takeMaxUint256);
        }
    }

    function test_should_request_redeem_with_maxUint256() public {
        bool isDirect = false;
        bool takeMaxUint256 = true;

        for (uint256 i = 0; i < vaults.length; ++i) {
            _baseTest(vaults[i], isDirect, takeMaxUint256);
        }
    }

    function test_should_request_redeem_to_external_receiver() public {
        for (uint256 i = 0; i < vaults.length; ++i) {
            address vault = vaults[i];
            ISymbioticWithdrawalQueue queue = getQueue(vault);

            uint256 shares = depositIntoVault(vault, DEPOSIT_AMOUNT_USDC);
            approveAsSender(sender, vault, walletAddr, shares);

            uint256 expectedTokenId = queue.totalRequests();

            bytes memory executeActionCallData = executeActionCalldata(
                SymbioticEncode.requestRedeem(shares, vault, sender, alice), false
            );
            wallet.execute(address(cut_SymbioticRequestRedeem), executeActionCallData, 0);

            assertEq(queue.ownerOf(expectedTokenId), alice);
        }
    }

    /*//////////////////////////////////////////////////////////////////////////
                                     HELPERS
    //////////////////////////////////////////////////////////////////////////*/
    function _baseTest(address _vault, bool _isDirect, bool _takeMaxUint256) internal {
        ISymbioticWithdrawalQueue queue = getQueue(_vault);

        uint256 shares = depositIntoVault(_vault, DEPOSIT_AMOUNT_USDC);
        assertGt(shares, 0);

        approveAsSender(sender, _vault, walletAddr, shares);

        uint256 expectedTokenId = queue.totalRequests();

        bytes memory executeActionCallData = executeActionCalldata(
            SymbioticEncode.requestRedeem(
                _takeMaxUint256 ? type(uint256).max : shares, _vault, sender, address(0)
            ),
            _isDirect
        );
        wallet.execute(address(cut_SymbioticRequestRedeem), executeActionCallData, 0);

        // request NFT is minted to the user's wallet
        assertEq(queue.ownerOf(expectedTokenId), walletAddr);
        assertEq(queue.totalRequests(), expectedTokenId + 1);

        // full share amount is requested, nothing claimed yet
        (uint256 requestedShares, uint256 sharesClaimed,) = queue.requests(expectedTokenId);
        assertEq(requestedShares, shares);
        assertEq(sharesClaimed, 0);

        // shares left both the sender and the wallet
        assertEq(IERC20(_vault).balanceOf(sender), 0);
        assertEq(IERC20(_vault).balanceOf(walletAddr), 0);
    }
}

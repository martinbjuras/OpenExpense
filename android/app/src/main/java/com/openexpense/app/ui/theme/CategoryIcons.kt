package com.openexpense.app.ui.theme

import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.Coffee
import androidx.compose.material.icons.rounded.CreditCard
import androidx.compose.material.icons.rounded.DirectionsCar
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.Flight
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.MoreHoriz
import androidx.compose.material.icons.rounded.Pets
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Restaurant
import androidx.compose.material.icons.rounded.School
import androidx.compose.material.icons.rounded.ShoppingBag
import androidx.compose.material.icons.rounded.ShoppingBasket
import androidx.compose.material.icons.rounded.Spa
import androidx.compose.ui.graphics.vector.ImageVector

object CategoryIcons {
    val availableIcons: List<Pair<String, ImageVector>> = listOf(
        "fork.knife" to Icons.Rounded.Restaurant,
        "cup.and.saucer.fill" to Icons.Rounded.Coffee,
        "basket.fill" to Icons.Rounded.ShoppingBasket,
        "car.fill" to Icons.Rounded.DirectionsCar,
        "bag.fill" to Icons.Rounded.ShoppingBag,
        "bolt.fill" to Icons.Rounded.Bolt,
        "play.fill" to Icons.Rounded.PlayArrow,
        "heart.fill" to Icons.Rounded.Favorite,
        "house.fill" to Icons.Rounded.Home,
        "airplane" to Icons.Rounded.Flight,
        "graduationcap.fill" to Icons.Rounded.School,
        "pawprint.fill" to Icons.Rounded.Pets,
        "leaf.fill" to Icons.Rounded.Spa,
        "creditcard.fill" to Icons.Rounded.CreditCard,
        "ellipsis.circle.fill" to Icons.Rounded.MoreHoriz
    )

    fun resolve(iconKey: String): ImageVector {
        return availableIcons.firstOrNull { it.first == iconKey }?.second ?: Icons.Rounded.MoreHoriz
    }
}
